"""Retire Flutter's legacy worker without reloading private draft editors."""
import argparse
from pathlib import Path
import re


def prepare(output, source_worker):
    output, source_worker = Path(output), Path(source_worker)
    bootstrap = output / 'flutter_bootstrap.js'
    if not (output / 'index.html').is_file() or not bootstrap.is_file():
        raise ValueError('Complete Flutter Web build required')
    if re.search(r'_flutter\.loader\.load\(\s*\{[^)]*serviceWorkerSettings', bootstrap.read_text()):
        raise ValueError('Custom bootstrap must not register the legacy worker')
    worker = source_worker.read_bytes()
    if b'client.navigate' in worker or b'clients.matchAll' in worker:
        raise ValueError('Worker must not reload active clients')
    destination = output / 'flutter_service_worker.js'
    temporary = output / 'flutter_service_worker.js.pending'
    temporary.write_bytes(worker)
    temporary.replace(destination)
    if destination.read_bytes() != worker:
        raise RuntimeError('Worker copy verification failed')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('output', type=Path)
    parser.add_argument('--source-worker', type=Path, default=Path('web/flutter_service_worker.js'))
    args = parser.parse_args()
    prepare(args.output, args.source_worker)
    print('Safe Web bootstrap and worker verified')
