import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/global_search_service.dart';
import '../../core/models/user.dart';
import '../../core/models/department.dart';
import '../../core/models/subject.dart';
import '../../core/models/zone.dart';
import '../../core/models/session.dart';
import '../../core/models/academic_structure.dart';
import '../../core/models/classroom.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  final _searchController = TextEditingController();
  GlobalSearchResults? _results;
  bool _isSearching = false;
  String? _error;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = null;
        _isSearching = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _error = null;
    });

    try {
      final results = await GlobalSearchService().search(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Search failed: $e';
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Global Search'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: _performSearch,
              decoration: InputDecoration(
                hintText: 'Search students, teachers, departments, subjects, zones, sessions...',
                prefixIcon: const Icon(AppIcons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(AppIcons.close),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),
          ),
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isSearching) {
      return const LoadingIndicator(message: 'Searching...');
    }

    if (_error != null) {
      return ErrorState(
        message: _error!,
        onRetry: () => _performSearch(_searchController.text),
      );
    }

    if (_results == null) {
      return const EmptyState(
        message: 'Search across the entire college',
        subtitle: 'Find students, teachers, departments, subjects, zones, sessions, and more',
        icon: AppIcons.search,
      );
    }

    if (_results!.isEmpty) {
      return const EmptyState(
        message: 'No results found',
        subtitle: 'Try a different search term',
        icon: AppIcons.search,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Text(
          '${_results!.totalCount} result${_results!.totalCount == 1 ? '' : 's'} found',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.mutedText),
        ),
        const SizedBox(height: 8),
        if (_results!.users.isNotEmpty) ...[
          _SectionHeader(title: 'People', icon: AppIcons.people, color: AppColors.primary),
          ..._results!.users.map((u) => _UserResultCard(user: u)),
        ],
        if (_results!.departments.isNotEmpty) ...[
          _SectionHeader(title: 'Departments', icon: AppIcons.business, color: AppColors.accent),
          ..._results!.departments.map((d) => _DepartmentResultCard(department: d)),
        ],
        if (_results!.subjects.isNotEmpty) ...[
          _SectionHeader(title: 'Subjects', icon: AppIcons.book, color: AppColors.warning),
          ..._results!.subjects.map((s) => _SubjectResultCard(subject: s)),
        ],
        if (_results!.zones.isNotEmpty) ...[
          _SectionHeader(title: 'Zones', icon: AppIcons.location, color: AppColors.success),
          ..._results!.zones.map((z) => _ZoneResultCard(zone: z)),
        ],
        if (_results!.sessions.isNotEmpty) ...[
          _SectionHeader(title: 'Sessions', icon: AppIcons.playCircle, color: AppColors.danger),
          ..._results!.sessions.map((s) => _SessionResultCard(session: s)),
        ],
        if (_results!.sections.isNotEmpty) ...[
          _SectionHeader(title: 'Sections', icon: AppIcons.numbers, color: AppColors.premiumPurple),
          ..._results!.sections.map((s) => _SectionResultCard(section: s)),
        ],
        if (_results!.classrooms.isNotEmpty) ...[
          _SectionHeader(title: 'Classrooms', icon: AppIcons.school, color: AppColors.accent),
          ..._results!.classrooms.map((c) => _ClassroomResultCard(classroom: c)),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _SectionHeader({required this.title, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ResultCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkText),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(AppIcons.chevronRight, size: 16, color: AppColors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserResultCard extends StatelessWidget {
  final User user;
  const _UserResultCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final color = user.role == 'student'
        ? AppColors.primary
        : user.role == 'teacher'
            ? AppColors.premiumPurple
            : AppColors.danger;
    final icon = user.role == 'student'
        ? AppIcons.student
        : user.role == 'teacher'
            ? AppIcons.teacher
            : AppIcons.admin;

    return _ResultCard(
      icon: icon,
      color: color,
      title: user.name,
      subtitle: '${user.role} • ${user.department ?? 'N/A'} ${user.section ?? ''} • ${user.email}',
      onTap: () => context.push('/admin/users'),
    );
  }
}

class _DepartmentResultCard extends StatelessWidget {
  final Department department;
  const _DepartmentResultCard({required this.department});

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      icon: AppIcons.business,
      color: AppColors.accent,
      title: department.name,
      subtitle: '${department.code} • ${department.hod ?? 'No HOD assigned'}',
      onTap: () => context.push('/admin/departments'),
    );
  }
}

class _SubjectResultCard extends StatelessWidget {
  final Subject subject;
  const _SubjectResultCard({required this.subject});

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      icon: AppIcons.book,
      color: AppColors.warning,
      title: subject.name,
      subtitle: '${subject.code} • ${subject.department ?? 'N/A'} • ${subject.teacherName ?? 'No teacher'}',
      onTap: () => context.push('/admin/timetable'),
    );
  }
}

class _ZoneResultCard extends StatelessWidget {
  final Zone zone;
  const _ZoneResultCard({required this.zone});

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      icon: AppIcons.location,
      color: AppColors.success,
      title: '${zone.department ?? ''} ${zone.section}',
      subtitle: '${zone.subject ?? 'N/A'} • P${zone.periodNo} • ${zone.dayOfWeek} ${zone.startTime}-${zone.endTime}',
      onTap: () => context.push('/zones'),
    );
  }
}

class _SessionResultCard extends StatelessWidget {
  final Session session;
  const _SessionResultCard({required this.session});

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      icon: AppIcons.playCircle,
      color: AppColors.danger,
      title: '${session.subject ?? 'Session'} • ${session.section ?? ''}',
      subtitle: '${session.date} • ${session.status} • ${session.department ?? ''}',
      onTap: () => context.push('/admin/analytics'),
    );
  }
}

class _SectionResultCard extends StatelessWidget {
  final Section section;
  const _SectionResultCard({required this.section});

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      icon: AppIcons.numbers,
      color: AppColors.premiumPurple,
      title: 'Section ${section.label}',
      subtitle: '${section.department ?? 'N/A'} • ${section.year ?? ''}',
      onTap: () => context.push('/admin/academic-structure'),
    );
  }
}

class _ClassroomResultCard extends StatelessWidget {
  final Classroom classroom;
  const _ClassroomResultCard({required this.classroom});

  @override
  Widget build(BuildContext context) {
    return _ResultCard(
      icon: AppIcons.school,
      color: AppColors.accent,
      title: classroom.name,
      subtitle: '${classroom.code} • ${classroom.building ?? 'N/A'} • Capacity: ${classroom.capacity ?? 'N/A'}',
      onTap: () => context.push('/admin/timetable'),
    );
  }
}