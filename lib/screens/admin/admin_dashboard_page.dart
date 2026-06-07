import 'package:flutter/material.dart';

import 'package:student_club_app/widgets/app_header_card.dart';
import 'package:student_club_app/widgets/info_card.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(18),
      child: Column(
        children: [
          AppHeaderCard(
            title: 'Super Admin',
            subtitle: 'Review group requests and manage the app.',
            icon: Icons.admin_panel_settings_rounded,
          ),

          SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: CountCard(
                  title: 'Users',
                  collectionName: 'users',
                  icon: Icons.people_rounded,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: CountCard(
                  title: 'Groups',
                  collectionName: 'groups',
                  icon: Icons.groups_rounded,
                ),
              ),
            ],
          ),

          SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: CountCard(
                  title: 'Activities',
                  collectionName: 'events',
                  icon: Icons.event_rounded,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: InfoCard(
                  title: 'Role System',
                  value: 'Super',
                  icon: Icons.verified_user_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
