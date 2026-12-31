step "Task guides: run every Python example and reject a wrong result"
PYTHONPATH=target/assistant-wheel python3 tools/document_examples.py --self-test
PYTHONPATH=target/assistant-wheel python3 tools/document_examples.py
