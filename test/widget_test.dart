import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ner_v04/main.dart';
import 'package:ner_v04/models/analysis_models.dart';
import 'package:ner_v04/services/api_service.dart';

class FakeAnalysisApi implements AnalysisApi {
  FakeAnalysisApi({this.shouldFail = false});

  final bool shouldFail;

  @override
  Future<bool> checkHealth() async => !shouldFail;

  @override
  Future<AnalysisResponse> analyze(String text) async {
    if (shouldFail) {
      throw const ApiException(
        'Could not analyze text. Check that the backend is running.',
      );
    }
    return AnalysisResponse(
      summary: const AnalysisSummary(
        textLength: 46,
        paragraphCount: 1,
        sentenceCount: 1,
        chunkCount: 1,
        entityCount: 3,
        peopleCount: 1,
        organizationCount: 1,
        locationCount: 1,
        relationshipCount: 1,
        processingTimeMs: 42.5,
      ),
      entities: const [
        EntityResult(
          entityId: 1,
          text: 'Tim Cook',
          type: 'PER',
          start: 0,
          end: 8,
          confidence: 0.97,
          paragraphIndex: 1,
          sentenceIndex: 1,
          sentenceInParagraph: 1,
          evidence: 'Tim Cook is the CEO of Apple in California.',
        ),
        EntityResult(
          entityId: 2,
          text: 'Apple',
          type: 'ORG',
          start: 23,
          end: 28,
          confidence: 0.98,
          paragraphIndex: 1,
          sentenceIndex: 1,
          sentenceInParagraph: 1,
          evidence: 'Tim Cook is the CEO of Apple in California.',
        ),
        EntityResult(
          entityId: 3,
          text: 'California',
          type: 'LOC',
          start: 32,
          end: 42,
          confidence: 0.99,
          paragraphIndex: 1,
          sentenceIndex: 1,
          sentenceInParagraph: 1,
          evidence: 'Tim Cook is the CEO of Apple in California.',
        ),
      ],
      relationships: const [
        RelationshipResult(
          relationshipId: 'R001',
          person: 'Tim Cook',
          organizations: ['Apple'],
          locations: ['California'],
          evidence: 'Tim Cook is the CEO of Apple in California.',
          paragraphIndex: 1,
          sentenceIndex: 1,
          mappingType: 'sentence_cooccurrence',
        ),
      ],
      associationGroups: const [],
    );
  }
}

void main() {
  testWidgets('shows the NER analysis workspace', (tester) async {
    await tester.pumpWidget(NerApp(apiService: FakeAnalysisApi()));
    await tester.pumpAndSettle();

    expect(find.text('NER Analysis'), findsOneWidget);
    expect(find.byKey(const Key('input-text-field')), findsOneWidget);
    expect(find.byKey(const Key('analyze-button')), findsOneWidget);
  });

  testWidgets('renders entities and evidence after analysis', (tester) async {
    await tester.pumpWidget(NerApp(apiService: FakeAnalysisApi()));
    await tester.pumpAndSettle();

    final analyzeButton = find.byKey(const Key('analyze-button'));
    await tester.ensureVisible(analyzeButton);
    await tester.tap(analyzeButton);
    await tester.pumpAndSettle();

    expect(find.text('People found: 1'), findsOneWidget);
    expect(find.text('Tim Cook'), findsWidgets);
    expect(find.text('Apple'), findsWidgets);
    expect(find.text('California'), findsWidgets);
    expect(
      find.text('Tim Cook is the CEO of Apple in California.'),
      findsOneWidget,
    );
  });

  testWidgets('shows backend error state', (tester) async {
    await tester.pumpWidget(
      NerApp(apiService: FakeAnalysisApi(shouldFail: true)),
    );
    await tester.pumpAndSettle();

    final analyzeButton = find.byKey(const Key('analyze-button'));
    await tester.ensureVisible(analyzeButton);
    await tester.tap(analyzeButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not analyze text. Check that the backend is running.'),
      findsOneWidget,
    );
  });
}
