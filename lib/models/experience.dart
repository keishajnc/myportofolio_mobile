import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

const experienceCategories = {
  'internship': 'Internship',
  'research': 'Research',
  'volunteer': 'Volunteer',
  'part-time': 'Part-Time',
  'full-time': 'Full-Time',
  'freelance': 'Freelance',
};

/// Matches main.serializers.ExperienceSerializer in the Django backend.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    this.id,
    required this.title,
    required this.organization,
    required this.description,
    this.category = 'full-time',
    this.thumbnail = '',
    this.startedAt,
    this.endedAt,
    this.isOngoing = true,
    this.starCount = 0,
    this.isStarred = false,
    this.starredByNames = '',
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String organization;
  final String description;
  @JsonKey(defaultValue: 'full-time')
  final String category;
  @JsonKey(defaultValue: '')
  final String thumbnail;
  @JsonKey(includeToJson: false)
  final DateTime? startedAt;
  @JsonKey(includeToJson: false)
  final DateTime? endedAt;
  @JsonKey(includeToJson: false, defaultValue: true)
  final bool isOngoing;
  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;
  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;
  @JsonKey(includeToJson: false, defaultValue: '')
  final String starredByNames;

  String get categoryLabel => experienceCategories[category] ?? category;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);
}
