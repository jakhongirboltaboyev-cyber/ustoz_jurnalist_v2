from fastapi.testclient import TestClient
from backend.app import create_app

def test_removed_pr_routes_do_not_exist(tmp_path):
    app = create_app('sqlite:///'+str(tmp_path/'account.db'), 'test', testing=True, serve_web=False)
    with TestClient(app, base_url='https://testserver') as client:
        for path in ['/v1/pr/status', '/v1/pr/generate', '/v1/pr-center/action']:
            for method in ['get', 'post']:
                assert getattr(client, method)(path).status_code == 404
