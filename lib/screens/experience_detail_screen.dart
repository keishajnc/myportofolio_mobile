import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';

class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({required this.experience, super.key});

  final Experience experience;

  @override
  Widget build(BuildContext context) {
    final fields = <String, String>{
      'ID': experience.id ?? '-',
      'Title': experience.title,
      'Organization': experience.organization,
      'Description': experience.description,
      'Category': '${experience.categoryLabel} (${experience.category})',
      'Thumbnail URL': experience.thumbnail.isEmpty
          ? '-'
          : experience.thumbnail,
      'Started At': experience.startedAt?.toIso8601String() ?? '-',
      'Ended At': experience.endedAt?.toIso8601String() ?? '-',
      'Is Ongoing': experience.isOngoing ? 'Ya' : 'Tidak',
      'Star Count': '${experience.starCount}',
      'Is Starred': experience.isStarred ? 'Ya' : 'Tidak',
      'Starred By Names': experience.starredByNames.isEmpty
          ? '-'
          : experience.starredByNames,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Experience')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (experience.thumbnail.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Image.network(
                experience.thumbnail,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Text('Gambar tidak dapat dimuat.'),
              ),
            ),
          for (final field in fields.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.key,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SelectableText(field.value),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
