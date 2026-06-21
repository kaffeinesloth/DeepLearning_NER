class AnalysisSummary {
  const AnalysisSummary({
    required this.textLength,
    required this.paragraphCount,
    required this.sentenceCount,
    required this.chunkCount,
    required this.entityCount,
    required this.peopleCount,
    required this.organizationCount,
    required this.locationCount,
    required this.relationshipCount,
    required this.processingTimeMs,
  });

  factory AnalysisSummary.fromJson(Map<String, dynamic> json) {
    return AnalysisSummary(
      textLength: json['text_length'] as int,
      paragraphCount: json['paragraph_count'] as int,
      sentenceCount: json['sentence_count'] as int,
      chunkCount: json['chunk_count'] as int,
      entityCount: json['entity_count'] as int,
      peopleCount: json['people_count'] as int,
      organizationCount: json['organization_count'] as int,
      locationCount: json['location_count'] as int,
      relationshipCount: json['relationship_count'] as int? ?? 0,
      processingTimeMs: (json['processing_time_ms'] as num).toDouble(),
    );
  }

  final int textLength;
  final int paragraphCount;
  final int sentenceCount;
  final int chunkCount;
  final int entityCount;
  final int peopleCount;
  final int organizationCount;
  final int locationCount;
  final int relationshipCount;
  final double processingTimeMs;

  Map<String, dynamic> toJson() => {
    'text_length': textLength,
    'paragraph_count': paragraphCount,
    'sentence_count': sentenceCount,
    'chunk_count': chunkCount,
    'entity_count': entityCount,
    'people_count': peopleCount,
    'organization_count': organizationCount,
    'location_count': locationCount,
    'relationship_count': relationshipCount,
    'processing_time_ms': processingTimeMs,
  };
}

class EntityResult {
  const EntityResult({
    required this.entityId,
    required this.text,
    required this.type,
    required this.start,
    required this.end,
    required this.confidence,
    required this.paragraphIndex,
    required this.sentenceIndex,
    required this.sentenceInParagraph,
    required this.evidence,
  });

  factory EntityResult.fromJson(Map<String, dynamic> json) {
    return EntityResult(
      entityId: json['entity_id'] as int,
      text: json['text'] as String,
      type: json['type'] as String,
      start: json['start'] as int,
      end: json['end'] as int,
      confidence: (json['confidence'] as num).toDouble(),
      paragraphIndex: json['paragraph_index'] as int,
      sentenceIndex: json['sentence_index'] as int,
      sentenceInParagraph: json['sentence_in_paragraph'] as int,
      evidence: json['evidence'] as String,
    );
  }

  final int entityId;
  final String text;
  final String type;
  final int start;
  final int end;
  final double confidence;
  final int paragraphIndex;
  final int sentenceIndex;
  final int sentenceInParagraph;
  final String evidence;

  Map<String, dynamic> toJson() => {
    'entity_id': entityId,
    'text': text,
    'type': type,
    'start': start,
    'end': end,
    'confidence': confidence,
    'paragraph_index': paragraphIndex,
    'sentence_index': sentenceIndex,
    'sentence_in_paragraph': sentenceInParagraph,
    'evidence': evidence,
  };
}

class RelationshipResult {
  const RelationshipResult({
    required this.relationshipId,
    required this.person,
    required this.organizations,
    required this.locations,
    required this.evidence,
    required this.paragraphIndex,
    required this.sentenceIndex,
    required this.mappingType,
  });

  factory RelationshipResult.fromJson(Map<String, dynamic> json) {
    return RelationshipResult(
      relationshipId: json['relationship_id'] as String,
      person: json['person'] as String,
      organizations: List<String>.from(json['organizations'] as List),
      locations: List<String>.from(json['locations'] as List),
      evidence: json['evidence'] as String,
      paragraphIndex: json['paragraph_index'] as int,
      sentenceIndex: json['sentence_index'] as int,
      mappingType: json['mapping_type'] as String,
    );
  }

  final String relationshipId;
  final String person;
  final List<String> organizations;
  final List<String> locations;
  final String evidence;
  final int paragraphIndex;
  final int sentenceIndex;
  final String mappingType;

  Map<String, dynamic> toJson() => {
    'relationship_id': relationshipId,
    'person': person,
    'organizations': organizations,
    'locations': locations,
    'evidence': evidence,
    'paragraph_index': paragraphIndex,
    'sentence_index': sentenceIndex,
    'mapping_type': mappingType,
  };
}

class AssociationGroup {
  const AssociationGroup({
    required this.associationId,
    required this.paragraphIndex,
    required this.sentenceIndex,
    required this.status,
    required this.people,
    required this.organizations,
    required this.locations,
    required this.evidence,
  });

  factory AssociationGroup.fromJson(Map<String, dynamic> json) {
    return AssociationGroup(
      associationId: json['association_id'] as String,
      paragraphIndex: json['paragraph_index'] as int,
      sentenceIndex: json['sentence_index'] as int,
      status: json['status'] as String,
      people: List<String>.from(json['people'] as List),
      organizations: List<String>.from(json['organizations'] as List),
      locations: List<String>.from(json['locations'] as List),
      evidence: json['evidence'] as String,
    );
  }

  final String associationId;
  final int paragraphIndex;
  final int sentenceIndex;
  final String status;
  final List<String> people;
  final List<String> organizations;
  final List<String> locations;
  final String evidence;

  Map<String, dynamic> toJson() => {
    'association_id': associationId,
    'paragraph_index': paragraphIndex,
    'sentence_index': sentenceIndex,
    'status': status,
    'people': people,
    'organizations': organizations,
    'locations': locations,
    'evidence': evidence,
  };
}

class AnalysisResponse {
  const AnalysisResponse({
    required this.summary,
    required this.entities,
    required this.relationships,
    required this.associationGroups,
  });

  factory AnalysisResponse.fromJson(Map<String, dynamic> json) {
    return AnalysisResponse(
      summary: AnalysisSummary.fromJson(
        json['summary'] as Map<String, dynamic>,
      ),
      entities: (json['entities'] as List)
          .map((item) => EntityResult.fromJson(item as Map<String, dynamic>))
          .toList(),
      relationships: (json['relationships'] as List)
          .map(
            (item) => RelationshipResult.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      associationGroups: (json['association_groups'] as List)
          .map(
            (item) => AssociationGroup.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  final AnalysisSummary summary;
  final List<EntityResult> entities;
  final List<RelationshipResult> relationships;
  final List<AssociationGroup> associationGroups;

  Map<String, dynamic> toJson() => {
    'summary': summary.toJson(),
    'entities': entities.map((entity) => entity.toJson()).toList(),
    'relationships': relationships
        .map((relationship) => relationship.toJson())
        .toList(),
    'association_groups': associationGroups
        .map((association) => association.toJson())
        .toList(),
  };
}
