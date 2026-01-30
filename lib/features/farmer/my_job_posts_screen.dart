import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';

class MyJobPostsScreen extends StatefulWidget {
  const MyJobPostsScreen({super.key});

  @override
  State<MyJobPostsScreen> createState() => _MyJobPostsScreenState();
}

class _MyJobPostsScreenState extends State<MyJobPostsScreen> {
  final SupabaseService _service = SupabaseService();
  List<JobPost> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
    if (userId == null) return;
    if (!mounted) return;
    setState(() => _loading = true);
    final posts = await _service.getJobPostsByFarmer(userId);
    if (!mounted) return;
    setState(() {
      _posts = posts;
      _loading = false;
    });
  }

  Future<void> _deletePost(String id) async {
    final success = await _service.deleteJobPost(id);
    if (!mounted) return;
    if (success) {
      setState(() => _posts.removeWhere((p) => p.id == id));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Post deleted')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to delete post')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is a farmer
    if (!RoleAccess.hasSpecificRole(context, UserRole.farmer)) {
      return RoleAccess.accessDeniedWidget(context, 'Farmers');
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Job Posts')),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _posts.isEmpty
              ? const Center(child: Text('No job posts yet'))
              : RefreshIndicator(
                onRefresh: _loadPosts,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _posts.length,
                  itemBuilder: (context, index) {
                    final post = _posts[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        title: Text(post.title),
                        subtitle: Text(
                          '${post.location} • ₹${post.payRate}/${post.payFrequency.displayText}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'delete') _deletePost(post.id);
                          },
                          itemBuilder:
                              (_) => [
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                        ),
                      ),
                    );
                  },
                ),
              ),
    );
  }
}
