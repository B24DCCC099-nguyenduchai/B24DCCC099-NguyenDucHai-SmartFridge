import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:fridge_chef_ai/services/gemini_service.dart';

void main() {
  test('sends an image to Gemini and parses detected ingredients', () async {
    http.Request? sentRequest;
    final service = GeminiService(
      apiKey: 'test-key',
      client: MockClient((request) async {
        sentRequest = request;
        return _geminiResponse('{"ingredients":["Cà chua","Trứng"]}');
      }),
    );

    final ingredients = await service.recognizeIngredients(
      Uint8List.fromList([1, 2, 3]),
      'image/jpeg',
    );

    expect(ingredients, ['Cà chua', 'Trứng']);
    expect(sentRequest!.url.host, 'generativelanguage.googleapis.com');
    expect(
      sentRequest!.url.path,
      contains('gemini-3.5-flash-lite:generateContent'),
    );
    expect(sentRequest!.url.queryParameters['key'], 'test-key');
    final requestBody = jsonDecode(sentRequest!.body) as Map<String, dynamic>;
    final generationConfig =
        requestBody['generationConfig'] as Map<String, dynamic>;
    expect(generationConfig['responseMimeType'], 'application/json');
    expect(
      (generationConfig['responseSchema'] as Map<String, dynamic>)['required'],
      ['ingredients'],
    );
    final contents = requestBody['contents'] as List;
    final parts = (contents.first as Map<String, dynamic>)['parts'] as List;
    final imagePart = parts[1] as Map<String, dynamic>;
    expect(
      (imagePart['inline_data'] as Map<String, dynamic>)['data'],
      base64Encode([1, 2, 3]),
    );
  });

  test('sends ingredients and parses Gemini recipe suggestions', () async {
    http.Request? sentRequest;
    final service = GeminiService(
      apiKey: 'test-key',
      client: MockClient((request) async {
        sentRequest = request;
        return _geminiResponse(
          '{"recipes":[{"name":"Trứng xào cà chua",'
          '"ingredients":["2 quả trứng"],'
          '"instructions":["Đánh trứng.","Chiên chín."]}]}',
        );
      }),
    );

    final recipes = await service.suggestRecipes(['Trứng', 'Cà chua']);

    expect(recipes, hasLength(1));
    expect(recipes.single.name, 'Trứng xào cà chua');
    expect(recipes.single.ingredients, ['2 quả trứng']);
    expect(recipes.single.instructions, ['Đánh trứng.', 'Chiên chín.']);
    final requestBody = jsonDecode(sentRequest!.body) as Map<String, dynamic>;
    final generationConfig =
        requestBody['generationConfig'] as Map<String, dynamic>;
    expect(
      (generationConfig['responseSchema'] as Map<String, dynamic>)['required'],
      ['recipes'],
    );
    final contents = requestBody['contents'] as List;
    final parts = (contents.first as Map<String, dynamic>)['parts'] as List;
    final prompt = (parts.first as Map<String, dynamic>)['text'] as String;
    expect(prompt, contains('Trứng, Cà chua'));
  });

  test('accepts fenced JSON and a top-level recipe list', () async {
    final service = GeminiService(
      apiKey: 'test-key',
      client: MockClient((_) async {
        return _geminiResponse(
          '```json\n'
          '[{"name":"Trứng chiên",'
          '"ingredients":["2 quả trứng"],'
          '"instructions":["Chiên trứng chín."]}]\n'
          '```',
        );
      }),
    );

    final recipes = await service.suggestRecipes(['Trứng']);

    expect(recipes, hasLength(1));
    expect(recipes.single.name, 'Trứng chiên');
  });

  test('accepts a top-level ingredient list', () async {
    final service = GeminiService(
      apiKey: 'test-key',
      client: MockClient((_) async => _geminiResponse('["Cà chua","Trứng"]')),
    );

    final ingredients = await service.recognizeIngredients(
      Uint8List.fromList([1]),
      'image/jpeg',
    );

    expect(ingredients, ['Cà chua', 'Trứng']);
  });

  test('reports missing API key without making a network request', () async {
    var requestSent = false;
    final service = GeminiService(
      apiKey: '',
      client: MockClient((_) async {
        requestSent = true;
        return _geminiResponse('{"ingredients":[]}');
      }),
    );

    await expectLater(
      service.suggestRecipes(['Trứng']),
      throwsA(isA<GeminiException>()),
    );
    expect(requestSent, isFalse);
  });
}

http.Response _geminiResponse(String resultJson) {
  return http.Response(
    jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': resultJson},
            ],
          },
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
}
