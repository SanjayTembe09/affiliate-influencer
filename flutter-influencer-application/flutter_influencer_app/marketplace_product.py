from datetime import datetime

from sqlalchemy import (
    Column,
    DateTime,
    Integer,
    Numeric,
    String,
    Text,
)

from app.core.database import Base


class MarketplaceProduct(Base):
    __tablename__ = "marketplace_products"

    id = Column(
        Integer,
        primary_key=True,
        autoincrement=True,
    )

    brand_id = Column(
        Integer,
        nullable=False,
        index=True,
    )

    title = Column(
        String(255),
        nullable=False,
    )

    description = Column(
        Text,
        nullable=False,
    )

    product_url = Column(
        Text,
        nullable=False,
    )

    image_url = Column(
        Text,
        nullable=True,
    )

    price = Column(
        Numeric(10, 2),
        nullable=False,
    )

    commission_percentage = Column(
        Numeric(5, 2),
        nullable=False,
    )

    status = Column(
        String(20),
        nullable=True,
        default="active",
        index=True,
    )

    created_at = Column(
        DateTime,
        nullable=True,
    )

    category = Column(
        String(50),
        nullable=True,
    )

    features = Column(
        Text,
        nullable=True,
    )

    promotional_message = Column(
        Text,
        nullable=True,
    )