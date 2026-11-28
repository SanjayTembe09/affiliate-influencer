from datetime import datetime

from sqlalchemy import (
    Column,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
)

from app.core.database import Base


class ProductPost(Base):
    __tablename__ = "product_posts"

    id = Column(
        Integer,
        primary_key=True,
        autoincrement=True,
    )

    user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )

    product_id = Column(
        Integer,
        nullable=False,
        index=True,
    )

    video_url = Column(
        Text,
        nullable=True,
    )

    video_status = Column(
        String(20),
        nullable=False,
        default="not_generated",
    )

    title = Column(
        String(255),
        nullable=False,
    )

    caption = Column(
        Text,
        nullable=False,
    )

    image_url = Column(
        Text,
        nullable=False,
    )

    tiktok_jpg_url = Column(
        Text,
        nullable=True,
    )

    product_url = Column(
        Text,
        nullable=False,
    )

    status = Column(
        String(20),
        nullable=False,
        default="draft",
        index=True,
    )

    created_at = Column(
        DateTime,
        nullable=False,
        default=datetime.utcnow,
    )

    updated_at = Column(
        DateTime,
        nullable=True,
        default=datetime.utcnow,
        onupdate=datetime.utcnow,
    )