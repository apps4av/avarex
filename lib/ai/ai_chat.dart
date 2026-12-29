import 'package:avaremp/ai/ai_database_tools.dart';
import 'package:avaremp/ai/ai_nav_tools.dart';
import 'package:avaremp/ai/ai_tools.dart';
import 'package:avaremp/ai/ai_usage.dart';
import 'package:avaremp/ai/ai_usage_ledger.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;

/// Runs a Flight Intelligence question and records every Gemini turn.
class AiChat {
  static const Set<String> _confirmTools = <String>{
    'create_plan_as_entered',
    'create_ifr_route',
    'load_saved_plan',
    'save_active_plan',
    'create_shape_file',
  };

  static bool requiresConfirmation(String name) {
    return AiDatabaseTools.isWrite(name) || _confirmTools.contains(name);
  }

  static const String modifyPermissionMessage =
      "Flight Intelligence will need permission to modify AvareX's internal data.";

  static Future<String> ask(
    GenerativeModel model,
    String query, {
    Future<bool> Function()? confirmChange,
  }) async {
    final Map<String, AutoFunctionDeclaration> functions = <String, AutoFunctionDeclaration>{
      for (final AutoFunctionDeclaration declaration in AiTools.declarations()) declaration.name: declaration,
    };
    final List<Content> history = <Content>[Content.text(query)];
    AiUsageMeter.reset();
    AiNavTools.pendingTab = null;
    try {
      for (int turn = 0; turn < AiTools.maxTurns; turn++) {
        final AiUsageSnapshot snapshot = await AiUsageLedger.instance.readMonth();
        if (!snapshot.hasBudget) {
          return AiUsage.capReachedMessage();
        }
        final GenerateContentResponse response = await model.generateContent(history);
        AiUsageMeter.addResponse(response);
        await _flush();

        final List<FunctionCall> functionCalls = response.functionCalls.toList();
        if (functionCalls.isEmpty) {
          final String? text = response.text;
          if (text == null) {
            return 'Error: no response from the server';
          }
          return AiTools.appendGrounding(text);
        }

        history.add(response.candidates.first.content);
        final List<Part> functionResponses = <Part>[];
        for (final FunctionCall functionCall in functionCalls) {
          Object? result;
          if (!functions.containsKey(functionCall.name)) {
            result = <String, Object?>{'error': 'Unknown tool ${functionCall.name}.'};
          } else if (requiresConfirmation(functionCall.name)) {
            final bool allowed = confirmChange != null && await confirmChange();
            if (!allowed) {
              result = <String, Object?>{'error': 'The pilot declined permission to modify AvareX data.'};
            } else {
              try {
                result = await functions[functionCall.name]!.callable(functionCall.args);
              } catch (e) {
                result = e.toString();
              }
            }
          } else {
            try {
              result = await functions[functionCall.name]!.callable(functionCall.args);
            } catch (e) {
              result = e.toString();
            }
          }
          functionResponses.add(FunctionResponse(functionCall.name, <String, Object?>{'result': result}));
        }
        history.add(Content('function', functionResponses));
        await _flush();
      }
      throw Exception('Max turns of ${AiTools.maxTurns} reached.');
    } catch (e) {
      await _flush();
      rethrow;
    }
  }

  static Future<void> _flush() async {
    final AiUsageDelta delta = AiUsageMeter.pending;
    if (delta.costUsd <= 0 && delta.inputTokens <= 0 && delta.outputTokens <= 0 && delta.searchQueries <= 0) {
      return;
    }
    AiUsageMeter.reset();
    try {
      await AiUsageLedger.instance.add(delta);
    } catch (_) {
      AiUsageMeter.add(delta);
    }
  }
}
