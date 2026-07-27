import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/widgets/report_card.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Navigate to admin settings
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Overview',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _StatsGrid(),
            const SizedBox(height: 24),
            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _QuickActionsGrid(),
            const SizedBox(height: 24),
            const Text(
              'Recent Activity',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _RecentActivityList(),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: const [
        ReportCard(
          title: 'Total Zones',
          value: '24',
          icon: Icons.location_on,
          color: Colors.blue,
        ),
        ReportCard(
          title: 'Active Sessions',
          value: '5',
          icon: Icons.play_circle,
          color: Colors.green,
        ),
        ReportCard(
          title: 'Total Students',
          value: '156',
          icon: Icons.people,
          color: Colors.purple,
        ),
        ReportCard(
          title: 'Total Teachers',
          value: '12',
          icon: Icons.person,
          color: Colors.orange,
        ),
      ],
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _ActionCard(
          title: 'Manage Zones',
          icon: Icons.location_on,
          color: Colors.blue,
          onTap: () => context.push('/zones'),
        ),
        _ActionCard(
          title: 'Manage Users',
          icon: Icons.people,
          color: Colors.purple,
          onTap: () {
            // Navigate to user management
          },
        ),
        _ActionCard(
          title: 'View Reports',
          icon: Icons.analytics,
          color: Colors.green,
          onTap: () {
            // Navigate to reports
          },
        ),
        _ActionCard(
          title: 'System Settings',
          icon: Icons.settings,
          color: Colors.orange,
          onTap: () {
            // Navigate to system settings
          },
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentActivityList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 5,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final activities = [
            _ActivityItem(
              title: 'New zone created',
              subtitle: 'Section A - Period 3',
              time: '5 minutes ago',
              icon: Icons.add_location,
              color: Colors.green,
            ),
            _ActivityItem(
              title: 'Teacher assigned',
              subtitle: 'John Doe to Section B',
              time: '15 minutes ago',
              icon: Icons.person_add,
              color: Colors.blue,
            ),
            _ActivityItem(
              title: 'Session ended',
              subtitle: 'Section C - Period 2',
              time: '30 minutes ago',
              icon: Icons.stop,
              color: Colors.orange,
            ),
            _ActivityItem(
              title: 'OD request approved',
              subtitle: 'Student #123 - Period 4',
              time: '1 hour ago',
              icon: Icons.check_circle,
              color: Colors.green,
            ),
            _ActivityItem(
              title: 'Zone updated',
              subtitle: 'Section D - Period 5',
              time: '2 hours ago',
              icon: Icons.edit,
              color: Colors.purple,
            ),
          ];
          return _ActivityTile(item: activities[index]);
        },
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final _ActivityItem item;

  const _ActivityTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: item.color.withValues(alpha: 0.1),
        child: Icon(item.icon, color: item.color, size: 20),
      ),
      title: Text(item.title),
      subtitle: Text(item.subtitle),
      trailing: Text(
        item.time,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }
}

class _ActivityItem {
  final String title;
  final String subtitle;
  final String time;
  final IconData icon;
  final Color color;

  const _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.icon,
    required this.color,
  });
}
