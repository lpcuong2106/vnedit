import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'edit.dart';

class Project {
  Project(this.folder);
  final Directory folder;
  File asset(String id) {
    if (!RegExp(r'^asset-[0-9]+$').hasMatch(id)) {
      throw FormatException('Invalid project asset');
    }
    return File('${folder.path}/$id');
  }

  Future<String> addAsset(String path) async {
    final id = 'asset-${DateTime.now().microsecondsSinceEpoch}';
    await File(path).copy(asset(id).path);
    return id;
  }

  File get source => File('${folder.path}/original');
  File get recipe => File('${folder.path}/edit.json');
  File get thumb => File('${folder.path}/thumb.png');

  static Future<Directory> _root() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/projects')
          .create(recursive: true);

  static Future<Project> create(String path) async {
    final project = Project(await (await _root()).createTemp('photo-'));
    try {
      await File(path).copy(project.source.path);
      project.save(const Edit());
      return project;
    } catch (_) {
      await project.folder.delete(recursive: true);
      rethrow;
    }
  }

  static Future<List<Project>> recent() async {
    final list = <Project>[];
    await for (final dir in (await _root()).list(followLinks: false)) {
      if (dir is Directory) {
        final project = Project(dir);
        if (await project.recipe.exists() && await project.source.exists()) {
          list.add(project);
        }
      }
    }
    list.sort(
      (a, b) =>
          b.recipe.lastModifiedSync().compareTo(a.recipe.lastModifiedSync()),
    );
    return list;
  }

  Future<Edit> read() async =>
      Edit.fromJson(jsonDecode(await recipe.readAsString())['edit']);

  // Small, atomic snapshots. Only write at the end of a gesture.
  void save(Edit edit) {
    final tmp = File('${recipe.path}.tmp');
    tmp.writeAsStringSync(jsonEncode({'version': 2, 'edit': edit.toJson()}));
    tmp.renameSync(recipe.path);
  }
}
