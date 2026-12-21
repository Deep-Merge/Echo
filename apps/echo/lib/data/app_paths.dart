import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// Where Echo keeps lesson data (under %APPDATA%\dev.echo\echo by default).
///
///   media/     imported and recorded audio, content-addressed
///   jobs/      one working folder per import job (worker stages)
///   features/  pitch and intensity tracks
///   takes/     the learner's recordings
class AppPaths {
  AppPaths(this.root);
  final Directory root;

  Directory get media => _sub('media');
  Directory get jobs => _sub('jobs');
  Directory get features => _sub('features');
  Directory get takes => _sub('takes');

  Directory jobDir(String jobId) => Directory(p.join(jobs.path, jobId));

  Directory _sub(String name) => Directory(p.join(root.path, name));

  String relative(String path) => p.relative(path, from: root.path).replaceAll(r'\', '/');
  String absolute(String relative) => p.normalize(p.join(root.path, relative));
}

final appPathsProvider = Provider<AppPaths>((ref) => throw UnimplementedError('appPathsProvider must be overridden in main()'));
