"""Agent memory system package."""

# Phase 1: Extraction & Writing
from .memory_extractor import MemoryExtractionLLM, MemoryValueChecker, ExtractedMemory
from .memory_deduplicator import MemoryDeduplicator
from .memory_writer import MemoryWriter

# Phase 2: Retrieval & Injection
from .memory_retriever import MemoryRetriever, RetrievedMemory
from .memory_prompt_injector import MemoryPromptInjector, MemoryInjectionConfig, DynamicContextWindowManager
from .memory_ttl_manager import MemoryTTLManager

# Phase 3: Optimization & Lifecycle
from .memory_forget_curve import EbbinghausForgetCurve
from .memory_lifecycle import MemoryWriteStateMachine, MemoryWritePipeline, WriteState

__all__ = [
    # Phase 1
    "MemoryExtractionLLM",
    "MemoryValueChecker",
    "ExtractedMemory",
    "MemoryDeduplicator",
    "MemoryWriter",
    # Phase 2
    "MemoryRetriever",
    "RetrievedMemory",
    "MemoryPromptInjector",
    "MemoryInjectionConfig",
    "DynamicContextWindowManager",
    "MemoryTTLManager",
    # Phase 3
    "EbbinghausForgetCurve",
    "MemoryWriteStateMachine",
    "MemoryWritePipeline",
    "WriteState",
]
