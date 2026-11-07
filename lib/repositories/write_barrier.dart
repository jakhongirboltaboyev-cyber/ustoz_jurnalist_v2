// Process-local tombstones stop late asynchronous writes after explicit account
// deletion. Guest and other-account prefixes are never retired.
final Set<String> _retiredStoragePrefixes = {};
void retireStorage(Iterable<String> prefixes) =>
    _retiredStoragePrefixes.addAll(prefixes);
bool storageRetired(String path) => _retiredStoragePrefixes.any(
  (p) => path == p || path.startsWith(p.endsWith('.') ? p : '$p/'),
);
void requireWritableStorage(String path) {
  if (storageRetired(path)) throw StateError('Account storage was deleted');
}
