import 'dart:io';

import 'package:path/path.dart' as p;

import 'worker_client.dart';

/// Finds the Python worker, in this order:
///
/// 1. `ECHO_WORKER_PYTHON`: a python.exe that can `import echo_worker`.
/// 2. Bundled with the app: `<Echo.exe dir>/worker/python.exe` (embedded
///    Python with echo_worker and its dependencies in site-packages).
/// 3. Development: `workers/echo_worker/.venv/Scripts/python.exe` in a parent
///    of the executable or the working directory (the repo checkout).
///
/// Returns null when none exists.
WorkerCommand? locateWorker({Map<String, String>? environment, String? executable, String? currentDirectory}) {
  final env = environment ?? Platform.environment;
  final exeDir = p.dirname(executable ?? Platform.resolvedExecutable);
  final cwd = currentDirectory ?? Directory.current.path;

  WorkerCommand command(String python, {String? cwd}) =>
      WorkerCommand(python, const ['-u', '-m', 'echo_worker'], workingDirectory: cwd ?? p.dirname(python));

  final override = env['ECHO_WORKER_PYTHON'];
  if (override != null && override.isNotEmpty && File(override).existsSync()) return command(override);

  final bundled = p.join(exeDir, 'worker', Platform.isWindows ? 'python.exe' : 'bin/python3');
  if (File(bundled).existsSync()) return command(bundled);

  final venvPython = Platform.isWindows ? p.join('.venv', 'Scripts', 'python.exe') : p.join('.venv', 'bin', 'python');
  for (final start in {exeDir, cwd}) {
    var dir = p.normalize(p.absolute(start));
    for (var i = 0; i < 10; i++) {
      final worker = p.join(dir, 'workers', 'echo_worker');
      final python = p.join(worker, venvPython);
      if (File(python).existsSync()) return command(python, cwd: worker);
      final parent = p.dirname(dir);
      if (parent == dir) break;
      dir = parent;
    }
  }
  return null;
}
