import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/course.dart';

class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course, required this.onTap});
  final Course course;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: Colors.white, borderRadius: BorderRadius.circular(17), child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(17), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(17)), child: SizedBox(height: 132, width: double.infinity, child: Image.network(course.imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: const Color(0xFFEAE9FF), child: const Icon(Icons.play_lesson_rounded, color: AppColors.primary, size: 48))))),
    Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(course.category.toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 9, letterSpacing: .8, fontWeight: FontWeight.w800)), const SizedBox(height: 5), Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.25, fontWeight: FontWeight.w700)), const SizedBox(height: 7), Text(course.instructor, style: const TextStyle(color: AppColors.muted, fontSize: 10)), const SizedBox(height: 9), Row(children: [const Icon(Icons.star_rounded, color: Color(0xFFFFB323), size: 15), const SizedBox(width: 3), Text('${course.rating}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)), const Spacer(), Text('\$${course.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink))])]))
  ])));
}
