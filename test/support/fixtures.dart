import 'dart:convert';
import 'dart:io';

import 'package:dead_button/app/app_controller.dart';
import 'package:dead_button/audio/feedback_service.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:dead_button/storage/app_repository.dart';

import 'memory_store.dart';

LevelDefinition fixtureLevel() => LevelDefinition.fromJson(
  jsonDecode(File('assets/levels/first_contact.json').readAsStringSync())
      as Map<String, dynamic>,
);

AppController fixtureController([MemoryStore? store]) =>
    AppController(AppRepository(store ?? MemoryStore()), FeedbackService(null));
