from backend.agent.orchestrator import is_memory_extraction_allowed


def test_data_bearing_intents_are_excluded_from_external_memory_extraction():
    assert not is_memory_extraction_allowed("nl2sql")
    assert not is_memory_extraction_allowed("analysis")


def test_non_data_chat_can_still_use_memory_extraction():
    assert is_memory_extraction_allowed("chat")
    assert is_memory_extraction_allowed("schema")
