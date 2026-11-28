import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'api_service.dart';

class ProductPostScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  final String? affiliateUrl;

  const ProductPostScreen({
    super.key,
    required this.product,
    this.affiliateUrl,
  });

  @override
  State<ProductPostScreen> createState() =>
      _ProductPostScreenState();
}

class _ProductPostScreenState
    extends State<ProductPostScreen> {
  bool _creatingPost = false; 
  bool _publishing = false;

  bool _generatingVideo = false;
  bool _downloadingVideo = false;
  bool _downloadingBrandVideo = false;

  String? _videoUrl;
  String? _videoError;

  VideoPlayerController? _videoController;
  // Brand-supplied product video
  VideoPlayerController? _brandVideoController;
  bool _brandVideoReady = false;
  String? _brandVideoError;

  Map<String, dynamic>? _productPost;

  bool _publishFacebook = false;
  bool _publishInstagram = false;
  bool _publishInstagramStory = false;
  bool _publishTikTok = false;

  String? _errorMessage;

  // Brand-supplied product media
  List<String> get _productImageUrls {
    final urls = [
      widget.product['image_url'],
      widget.product['image_url_2'],
      widget.product['image_url_3'],
    ];

    return urls
        .where((url) => url != null)
        .map((url) => url.toString().trim())
        .where((url) => url.isNotEmpty)
        .toList();
  }

  String get _brandProductVideoUrl {
    return (widget.product['video_url'] ?? '').toString().trim();
  }

  // =========================================================
  // CREATE PRODUCT POST
  // =========================================================

  Future<void> _createProductPost() async {
    final productId = widget.product['id'];

    if (productId == null) {
      _showMessage(
        'Selected product has no product ID.',
      );
      return;
    }

    setState(() {
      _creatingPost = true;
      _errorMessage = null;
    });

    try {
      final result =
          await ApiService.createSocialProductPost(
        productId: int.parse(
          productId.toString(),
        ),
        affiliateUrl: widget.affiliateUrl,
      );


      if (!mounted) return;

      if (result['success'] == true) {
        final post = result['post'];

        if (post is Map) {
          setState(() {
            _productPost =
                Map<String, dynamic>.from(post);
            _creatingPost = false;
          });

          _showMessage(
            'Product Post created successfully. '
            'Post ID: ${post['id'] ?? 'unknown'}',
          );
        } else {
          throw Exception(
            'Product Post data is missing.',
          );
        }
      } else {
        throw Exception(
          result['error']?.toString() ??
              result['message']?.toString() ??
              'Unable to create Product Post.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _creatingPost = false;
        _errorMessage = e.toString();
      });

      _showMessage(
        'Could not create Product Post.',
      );
    }
  }

  
  // =========================================================
  // PRODUCT PROMOTIONAL VIDEO
  // =========================================================

  Future<void> _generateProductVideo() async {
    if (_generatingVideo || _productPost == null) return;

    final postId = _productPost!['id'];

    if (postId == null) {
      _showMessage('Product Post ID is missing.');
      return;
    }

    setState(() {
      _generatingVideo = true;
      _videoError = null;
    });

    try {
      final result = await ApiService.generateProductPostVideo(
        postId: int.parse(postId.toString()),
      );

      if (!mounted) return;

      if (result['success'] != true ||
          result['video_url'] == null ||
          result['video_url'].toString().isEmpty) {
        throw Exception(
          result['error']?.toString() ??
              result['message']?.toString() ??
              'Video generation failed.',
        );
      }

      final videoUrl = result['video_url'].toString();

      setState(() {
        _videoUrl = videoUrl;
      });

      await _initializeVideoPlayer(videoUrl);

      if (!mounted) return;

      _showMessage('Product promotional video is ready.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _videoError = e.toString();
      });

      _showMessage('Could not generate promotional video.');
    } finally {
      if (mounted) {
        setState(() {
          _generatingVideo = false;
        });
      }
    }
  }

  Future<void> _initializeVideoPlayer(String videoUrl) async {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(videoUrl),
    );

    try {
      await controller.initialize();
      await controller.setLooping(true);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      final oldController = _videoController;

      setState(() {
        _videoController = controller;
      });

      await oldController?.dispose();
    } catch (e) {
      await controller.dispose();
      rethrow;
    }
  }

  
  Future<void> _downloadProductVideo() async {
    if (_downloadingVideo) return;

    final videoUrl = _videoUrl;

    if (videoUrl == null || videoUrl.isEmpty) {
      _showMessage('Generate the video before downloading.');
      return;
    }

    setState(() {
      _downloadingVideo = true;
    });

    try {
      await ApiService.downloadProductVideo(
        videoUrl: videoUrl,
      );

      if (!mounted) return;

      _showMessage('Video saved to your phone gallery.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Video download failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _downloadingVideo = false;
        });
      }
    }
  }

  Future<void> _copyAffiliateLink() async {
    final affiliateLink = widget.affiliateUrl?.trim() ?? '';

    if (affiliateLink.isEmpty) {
      _showMessage('Affiliate link is not available.');
      return;
    }

    await Clipboard.setData(
      ClipboardData(text: affiliateLink),
    );

    if (!mounted) return;

    _showMessage('Affiliate link copied.');
  }

  // =========================================================
  // PUBLISH PRODUCT POST
  // =========================================================

  Future<void> _publishProductPost() async {
    final post = _productPost;

    if (post == null) {
      _showMessage(
        'Please create the Product Post first.',
      );
      return;
    }

    final platforms = <String>[];

    if (_publishFacebook) {
      platforms.add('facebook');
    }

    if (_publishInstagram) {
      platforms.add('instagram');
    }

    if (_publishInstagramStory) {
      platforms.add('instagram_story');
    }

    if (_publishTikTok) {
      platforms.add('tiktok');
    }

    if (platforms.isEmpty) {
      _showMessage(
        'Please select at least one platform.',
      );
      return;
    }

    setState(() {
      _publishing = true;
      _errorMessage = null;
    });

    try {
      final postId = post['id'];

      if (postId == null) {
        throw Exception(
          'Product Post ID is missing.',
        );
      }

      final results = <Map<String, dynamic>>[];

      // =====================================================
      // Facebook / Instagram / Instagram Story
      // =====================================================

      final regularPlatforms = <String>[];

      if (_publishFacebook) {
        regularPlatforms.add('facebook');
      }

      if (_publishInstagram) {
        regularPlatforms.add('instagram');
      }

      if (_publishInstagramStory) {
        regularPlatforms.add('instagram_story');
      }

      if (regularPlatforms.isNotEmpty) {
        try {
          final result =
              await ApiService.publishProductPost(
            postId: int.parse(
              postId.toString(),
            ),
            platforms: regularPlatforms,
          );

          final regularResults =
              result['results'];

          if (regularResults is List) {
            for (final item in regularResults) {
              if (item is Map) {
                results.add(
                  Map<String, dynamic>.from(item),
                );
              }
            }
          }
        } catch (e) {
          for (final platform
              in regularPlatforms) {
            results.add({
              'platform': platform,
              'success': false,
              'status': 'FAILED',
              'error_message': e.toString(),
            });
          }
        }
      }

      // =====================================================
      // TikTok
      // =====================================================

      if (_publishTikTok) {
        try {
          final imageUrl =
              post['tiktok_jpg_url']
                  ?.toString();

          if (imageUrl == null ||
              imageUrl.isEmpty) {
            throw Exception(
              'TikTok JPG image is not available.',
            );
          }

          final title =
              post['title']?.toString() ?? '';

          final caption =
              post['caption']?.toString() ?? '';

          final tiktokResult =
              await ApiService.publishTikTokPhoto(
            imageUrl: imageUrl,
            title: title,
            description: caption,
            privacyLevel: 'SELF_ONLY',
            disableComment: false,
          );

          final tiktokData =
              tiktokResult['tiktok'];

          String status = 'UNKNOWN';
          bool success = false;

          if (tiktokData is Map) {
            status =
                tiktokData['status']
                        ?.toString() ??
                    'UNKNOWN';

            success =
                tiktokData['completed'] == true ||
                    status == 'PUBLISH_COMPLETE';
          }

          results.add({
            'platform': 'tiktok',
            'success': success,
            'status': status,
            'publish_id':
                tiktokData is Map
                    ? tiktokData['publish_id']
                    : null,
            'error_message': success
                ? null
                : tiktokData is Map
                    ? tiktokData['message']
                    : 'TikTok publishing failed.',
          });
        } catch (e) {
          results.add({
            'platform': 'tiktok',
            'success': false,
            'status': 'FAILED',
            'error_message': e.toString(),
          });
        }
      }

      if (!mounted) return;

      setState(() {
        _publishing = false;
      });

      int successful = 0;
      int failed = 0;

      for (final item in results) {
        if (item['success'] == true) {
          successful++;
        } else {
          failed++;
        }
      }

      _showPublishResult({
        'success': failed == 0,
        'summary': {
          'successful': successful,
          'failed': failed,
        },
        'results': results,
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _publishing = false;
        _errorMessage = e.toString();
      });

      _showMessage(
        'Publishing failed.',
      );
    }
  }

  // =========================================================
  // PUBLISH RESULT
  // =========================================================

  void _showPublishResult(
    Map<String, dynamic> result,
  ) {
    final summary = result['summary'];

    final successful = summary is Map
        ? summary['successful'] ?? 0
        : 0;

    final failed = summary is Map
        ? summary['failed'] ?? 0
        : 0;

    final results = result['results'];

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text(
            'Publication Result',
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Successful: $successful',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Failed: $failed',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                if (results is List)
                  ...results.map((item) {
                    if (item is! Map) {
                      return const SizedBox();
                    }

                    final platform =
                        item['platform']
                                ?.toString() ??
                            '';

                    final success =
                        item['success'] == true;

                    final status =
                        item['status']
                                ?.toString() ??
                            '';

                    final error =
                        item['error_message']
                            ?.toString();

                    return Padding(
                      padding:
                          const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Icon(
                            success
                                ? Icons.check_circle
                                : Icons.error,
                            color: success
                                ? Colors.green
                                : Colors.red,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,
                              children: [
                                Text(
                                  platform,
                                  style:
                                      const TextStyle(
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                                if (status.isNotEmpty)
                                  Text(status),
                                if (error != null &&
                                    error.isNotEmpty)
                                  Text(
                                    error,
                                    style:
                                        const TextStyle(
                                      color: Colors.red,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // MESSAGE
  // =========================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior:
            SnackBarBehavior.floating,
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    final title =
        product['title']?.toString() ??
            'Untitled Product';

    final description =
        product['description']?.toString() ??
            '';

    final imageUrl =
        product['image_url']?.toString() ??
            product['imageUrl']?.toString() ??
            '';

    final price =
        product['price']?.toString() ?? '0';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Product Post',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            16,
            16,
            16,
            32,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              _buildProductPreview(
                title: title,
                description: description,
                imageUrl: imageUrl,
                price: price,
              ),

              if (_brandProductVideoUrl.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildBrandProductVideoSection(),
              ],

              const SizedBox(height: 20),

              if (_productPost == null)
                _buildCreatePostButton(),

              if (_productPost != null) ...[
                _buildPostPreview(),

                const SizedBox(height: 24),

                _buildProductVideoSection(),

                const SizedBox(height: 24),

                _buildPlatformSelection(),

                const SizedBox(height: 20),

                _buildPublishButton(),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 20),
                _buildError(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // BRAND-SUPPLIED PRODUCT VIDEO SECTION
  // =========================================================

  Widget _buildBrandProductVideoSection() {
    final controller = _brandVideoController;

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Brand Product Video',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            if (_brandVideoError != null)
              Text(
                _brandVideoError!,
                style: const TextStyle(color: Colors.red),
              )
            else if (!_brandVideoReady || controller == null)
              const Center(
                child: CircularProgressIndicator(),
              )
            else ...[
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 280,
                  ),
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: VideoPlayer(controller),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),

              Center(
                child: IconButton(
                  iconSize: 36,
                  onPressed: () {
                    if (controller.value.isPlaying) {
                      controller.pause();
                    } else {
                      controller.play();
                    }

                    setState(() {});
                  },
                  icon: Icon(
                    controller.value.isPlaying
                        ? Icons.pause_circle
                        : Icons.play_circle,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _downloadingBrandVideo
                      ? null
                      : () async {
                          setState(() {
                            _downloadingBrandVideo = true;
                          });

                          try {
                            await ApiService.downloadProductVideo(
                              videoUrl: _brandProductVideoUrl,
                            );

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Brand product video saved to gallery.',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Video download failed: $e',
                                ),
                              ),
                            );
                          } finally {
                            if (mounted) {
                              setState(() {
                                _downloadingBrandVideo = false;
                              });
                            }
                          }
                        },
                  icon: _downloadingBrandVideo
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    _downloadingBrandVideo
                        ? 'Downloading...'
                        : 'Download Brand Video',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PRODUCT PROMOTIONAL VIDEO SECTION
  // =========================================================

  Widget _buildProductVideoSection() {
    final controller = _videoController;

    final affiliateUrl =
        widget.affiliateUrl?.trim() ?? '';

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Product Promotional Video',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            if (_generatingVideo) ...[
              const Center(
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text('Generating your promotional video...'),
              ),
            ],

            if (_videoUrl == null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _generatingVideo
                      ? null
                      : _generateProductVideo,
                  icon: const Icon(Icons.video_library),
                  label: const Text('Generate 20-Second Video'),
                ),
              ),

            if (_videoUrl != null) ...[
              if (controller != null &&
                  controller.value.isInitialized) ...[
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 280,
                    ),
                    child: AspectRatio(
                      aspectRatio: 9 / 16,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: VideoPlayer(controller),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                VideoProgressIndicator(
                  controller,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),

                Center(
                  child: IconButton(
                    iconSize: 36,
                    onPressed: () {
                      if (controller.value.isPlaying) {
                        controller.pause();
                      } else {
                        controller.play();
                      }

                      setState(() {});
                    },
                    icon: Icon(
                      controller.value.isPlaying
                          ? Icons.pause_circle
                          : Icons.play_circle,
                    ),
                  ),
                ),
              ] else ...[
                const Text(
                  'Video preview is unavailable. You can still download the video.',
                ),
              ],

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _downloadingVideo
                      ? null
                      : _downloadProductVideo,
                  icon: _downloadingVideo
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    _downloadingVideo
                        ? 'Downloading...'
                        : 'Download Video to Gallery',
                  ),
                ),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: affiliateUrl.isEmpty
                      ? null
                      : _copyAffiliateLink,
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy Affiliate Link'),
                ),
              ),
            ],

            if (_videoError != null) ...[
              const SizedBox(height: 12),
              Text(
                _videoError!,
                style: const TextStyle(
                  color: Colors.red,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

 
  // =========================================================
  // PRODUCT PREVIEW
  // =========================================================

  Widget _buildProductPreview({
    required String title,
    required String description,
    required String imageUrl,
    required String price,
  }) {
    final imageUrls = _productImageUrls.isNotEmpty
        ? _productImageUrls
        : (imageUrl.trim().isNotEmpty ? [imageUrl.trim()] : <String>[]);

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selected Product',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            ...imageUrls.map(
              (url) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    Center(
                      child: _buildLargeImage(
                        url,
                        height: 260,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          await ApiService.downloadProductImage(
                            imageUrl: url,
                          );

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Product image saved to gallery.'),
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Image download failed: $e'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.download),
                      label: const Text('Download Image'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Price: ₹$price',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            if (description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                description,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }


  // =========================================================
  // CREATE POST BUTTON
  // =========================================================

  Widget _buildCreatePostButton() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .primary,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Ready to create your Product Post?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          _buildActionButton(
            label: _creatingPost
                ? 'Creating Product Post...'
                : 'Create Product Post',
            icon: Icons.auto_awesome,
            onPressed: _creatingPost
                ? null
                : _createProductPost,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // PRODUCT POST PREVIEW
  // =========================================================

  Widget _buildPostPreview() {
    final post = _productPost!;

    final title =
        post['title']?.toString() ?? '';

    final caption =
        post['caption']?.toString() ?? '';

    final imageUrl =
        post['image_url']?.toString() ?? '';

    final productUrl =
        post['product_url']?.toString() ?? '';

    return Card(
      elevation: 3,
      child: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Text(
              'Product Post Preview',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: _buildLargeImage(
                imageUrl,
                height: 300,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(caption),

            const SizedBox(height: 14),

            const Text(
              'Product URL',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            if (productUrl.isNotEmpty)
              SelectableText(
                productUrl,
                style: const TextStyle(
                  color: Colors.blue,
                ),
              )
            else
              const Text(
                'No product URL available.',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PLATFORM SELECTION
  // =========================================================

  Widget _buildPlatformSelection() {
    return Card(
      elevation: 3,
      child: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Text(
              'Publish To',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            const Text(
              'Select the platforms where you want to publish this product.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 12),

            _buildPlatformTile(
              title: 'Facebook',
              icon: Icons.facebook,
              value: _publishFacebook,
              onChanged: (value) {
                setState(() {
                  _publishFacebook =
                      value ?? false;
                });
              },
            ),

            _buildPlatformTile(
              title: 'Instagram Feed',
              icon: Icons.camera_alt,
              value: _publishInstagram,
              onChanged: (value) {
                setState(() {
                  _publishInstagram =
                      value ?? false;
                });
              },
            ),

            _buildPlatformTile(
              title: 'Instagram Story',
              icon: Icons.auto_stories,
              subtitle:
                  'Product link will be retained for Story publishing.',
              value: _publishInstagramStory,
              onChanged: (value) {
                setState(() {
                  _publishInstagramStory =
                      value ?? false;
                });
              },
            ),

            _buildPlatformTile(
              title: 'TikTok',
              icon: Icons.music_note,
              subtitle:
                  'Publish the Product Post image directly to TikTok.',
              value: _publishTikTok,
              onChanged: (value) {
                setState(() {
                  _publishTikTok =
                      value ?? false;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PLATFORM TILE
  // =========================================================

  Widget _buildPlatformTile({
    required String title,
    required IconData icon,
    required bool value,
    required ValueChanged<bool?>
        onChanged,
    String? subtitle,
  }) {
    return Container(
      margin:
          const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: value
              ? Theme.of(context)
                  .colorScheme
                  .primary
              : Colors.grey.shade300,
        ),
        borderRadius:
            BorderRadius.circular(10),
        color: value
            ? Theme.of(context)
                .colorScheme
                .primary
                .withValues(alpha: 0.06)
            : null,
      ),
      child: CheckboxListTile(
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 4,
        ),
        secondary: Icon(icon),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: subtitle != null
            ? Text(subtitle)
            : null,
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  // =========================================================
  // PUBLISH BUTTON
  // =========================================================

  Widget _buildPublishButton() {
    final selectedCount =
        (_publishFacebook ? 1 : 0) +
            (_publishInstagram ? 1 : 0) +
            (_publishInstagramStory
                ? 1
                : 0) +
            (_publishTikTok ? 1 : 0);

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .primary,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            selectedCount == 0
                ? 'No platform selected'
                : '$selectedCount platform${selectedCount == 1 ? '' : 's'} selected',
            style: TextStyle(
              fontWeight:
                  FontWeight.bold,
              color: selectedCount == 0
                  ? Colors.red
                  : Colors.green,
            ),
          ),

          const SizedBox(height: 12),

          _buildActionButton(
            label: _publishing
                ? 'Publishing...'
                : 'Publish Product Post',
            icon: Icons.publish,
            onPressed: _publishing
                ? null
                : _publishProductPost,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // ACTION BUTTON
  // =========================================================

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback?
        onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: icon == Icons.auto_awesome &&
                _creatingPost
            ? const SizedBox(
                width: 20,
                height: 20,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : icon == Icons.publish &&
                    _publishing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : Icon(icon),
        label: Text(label),
        style:
            ElevatedButton.styleFrom(
          minimumSize:
              const Size(double.infinity, 56),
          padding:
              const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          textStyle:
              const TextStyle(
            fontSize: 16,
            fontWeight:
                FontWeight.bold,
          ),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // ERROR
  // =========================================================

  Widget _buildError() {
    final message =
        _errorMessage ?? '';

    if (message.isEmpty) {
      return const SizedBox();
    }

    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error,
              color: Colors.red,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style:
                    const TextStyle(
                  color: Colors.red,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // LARGE IMAGE
  // =========================================================

  Widget _buildLargeImage(
    String? url, {
    double height = 240,
  }) {
    if (url == null ||
        url.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Icon(
            Icons.image_not_supported,
            size: 60,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius:
          BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: height,
        color: Colors.grey.shade100,
        child: Image.network(
          url,
          width: double.infinity,
          height: height,
          fit: BoxFit.contain,
          errorBuilder:
              (_, __, ___) {
            return const Center(
              child: Icon(
                Icons.broken_image,
                size: 60,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    if (_brandProductVideoUrl.isNotEmpty) {
      _initializeBrandProductVideo();
    }
  }

  Future<void> _initializeBrandProductVideo() async {
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(_brandProductVideoUrl),
      );

      _brandVideoController = controller;

      await controller.initialize();
      await controller.setLooping(true);

      if (!mounted) return;

      setState(() {
        _brandVideoReady = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _brandVideoError = 'Unable to load brand product video: $e';
      });
    }
  }

  // =========================================================
  // DISPOSE VIDEO CONTROLLER
  // =========================================================

  @override
  void dispose() {
    _videoController?.dispose();
    _brandVideoController?.dispose();
    super.dispose();
  }
}
