#!/usr/bin/env python3
"""
Qdrant Collection initialization script.

Creates the user_memories collection with proper vector schema and payload indexes.
Run this once before deploying the agent memory system:

    python scripts/init_qdrant.py
"""

import asyncio
import logging
from qdrant_client import AsyncQdrantClient
from qdrant_client.models import VectorParams, Distance, PointStruct, PayloadSchemaType
import sys
import os

# Add parent dir to path for imports
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.config import get_settings

logger = logging.getLogger(__name__)
logging.basicConfig(level=logging.INFO)


async def init_qdrant():
    """Initialize Qdrant collection for agent memory system."""
    settings = get_settings()

    # Initialize async client
    client = AsyncQdrantClient(
        host=settings.qdrant_host,
        port=settings.qdrant_port,
        timeout=30.0,
    )

    try:
        # Test connection
        await client.get_collections()
        logger.info(f"✓ Connected to Qdrant at {settings.qdrant_host}:{settings.qdrant_port}")
    except Exception as e:
        logger.error(f"✗ Failed to connect to Qdrant: {e}")
        logger.error("Make sure Qdrant is running: docker run -p 6333:6333 qdrant/qdrant:v1.9.0")
        return False

    collection_name = settings.qdrant_collection

    # Check if collection already exists
    try:
        await client.get_collection(collection_name)
        logger.info(f"✓ Collection '{collection_name}' already exists")

        # Verify vector size and distance metric
        collection_info = await client.get_collection(collection_name)
        if collection_info.config.params.vectors.size != settings.qdrant_vector_size:
            logger.warning(
                f"⚠ Vector size mismatch: expected {settings.qdrant_vector_size}, "
                f"got {collection_info.config.params.vectors.size}"
            )
        return True
    except Exception as e:
        logger.info(f"Collection '{collection_name}' not found, creating...")

    try:
        # Create collection with vector params
        await client.create_collection(
            collection_name=collection_name,
            vectors_config=VectorParams(
                size=settings.qdrant_vector_size,
                distance=Distance.COSINE,
            ),
        )
        logger.info(
            f"✓ Created collection '{collection_name}' "
            f"(size={settings.qdrant_vector_size}, distance=Cosine)"
        )

        # Create payload indexes for efficient filtering
        # Index 1: user_id (KEYWORD - privacy isolation core)
        await client.create_payload_index(
            collection_name=collection_name,
            field_name="user_id",
            field_schema=PayloadSchemaType.KEYWORD,
        )
        logger.info("✓ Created payload index: user_id (KEYWORD)")

        # Index 2: memory_type (KEYWORD - type filtering)
        await client.create_payload_index(
            collection_name=collection_name,
            field_name="memory_type",
            field_schema=PayloadSchemaType.KEYWORD,
        )
        logger.info("✓ Created payload index: memory_type (KEYWORD)")

        # Index 3: created_at (INTEGER - time range queries)
        await client.create_payload_index(
            collection_name=collection_name,
            field_name="created_at",
            field_schema=PayloadSchemaType.INTEGER,
        )
        logger.info("✓ Created payload index: created_at (INTEGER)")

        logger.info(f"\n✅ Qdrant initialization completed successfully!")
        logger.info(
            f"Collection: {collection_name}\n"
            f"Vector dimension: {settings.qdrant_vector_size}\n"
            f"Distance metric: {settings.qdrant_distance}\n"
            f"Payload indexes: user_id, memory_type, created_at"
        )
        return True

    except Exception as e:
        logger.error(f"✗ Failed to create collection: {e}")
        return False
    finally:
        await client.close()


if __name__ == "__main__":
    success = asyncio.run(init_qdrant())
    sys.exit(0 if success else 1)
