import '../../repositories/local_repository_base.dart';
import '../../repositories/local_repository_web.dart';

Future<LocalRepository> openAdmissionRepository(String scope) async =>
    FileRepository('ustoz.admission.$scope');
