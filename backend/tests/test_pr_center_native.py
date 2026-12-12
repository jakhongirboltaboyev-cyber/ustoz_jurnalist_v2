import inspect
from backend.app import create_app

def test_removed_pr_factory_injection_is_not_available():
    assert 'pr_center_root' not in inspect.signature(create_app).parameters
