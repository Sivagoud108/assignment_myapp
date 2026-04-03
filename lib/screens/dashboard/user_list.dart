import 'package:assignment/appcolors/appcolors.dart';
import 'package:assignment/buttomsheet/add_member_bottom_sheet.dart';
import 'package:assignment/database/db_helper.dart';
import 'package:assignment/helper/vollyhelper.dart';
import 'package:assignment/screens/movieslist.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

// ── Main widget ───────────────────────────────────────────────────────────────
class UserList extends StatefulWidget {
  const UserList({super.key});

  @override
  State<UserList> createState() => _UserListState();
}

class _UserListState extends State<UserList> {
  bool isLoading = false;
  bool isLoadingMore = false;
  List users = [];
  bool isOnline = true;
  int currentPage = 1;
  int totalPages = 0;
  bool hasMorePages = true;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initLoad();
    _checkConnectivity();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    // Check actual current state immediately on launch
    final initial = await Connectivity().checkConnectivity();
    if (mounted) {
      setState(() {
        isOnline = initial != ConnectivityResult.none;
      });
    }

    // Then listen for future changes
    Connectivity().onConnectivityChanged.listen((result) {
      final nowOnline = result != ConnectivityResult.none;
      if (mounted) {
        setState(() {
          isOnline = nowOnline;
        });
      }
      if (nowOnline && users.isEmpty) {
        _syncWithServer();
      }
    });
  }

  Future<void> _syncWithServer() async {
    _showMessage("Back online! Syncing data...");
    currentPage = 1;
    hasMorePages = true;
    users.clear();
    await _loadUsers();
  }

  Future<void> _initLoad() async {
    final online = await _isOnline();
    if (online) {
      await _loadUsers();
    } else {
      await _loadFromDB();
    }
  }

  Future<void> _loadFromDB() async {
    setState(() => isLoading = true);
    final localUsers = await DBHelper.instance.getUsers();
    setState(() => isLoading = false);
    if (localUsers.isNotEmpty) {
      setState(() => users = localUsers);
      _showMessage(
        "Loaded ${localUsers.length} users from local database (Offline Mode)",
      );
    } else {
      _showError("No offline data found. Please connect to internet.");
    }
  }

  Future<bool> _isOnline() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  Future<void> _refreshUsers() async {
    currentPage = 1;
    hasMorePages = true;
    users.clear();
    await _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      isLoading = true;
      currentPage = 1;
      hasMorePages = true;
    });
    await _fetchUsers(page: currentPage, isInitialLoad: true);
  }

  Future<void> _loadMoreUsers() async {
    if (!hasMorePages || isLoadingMore) return;
    setState(() {
      isLoadingMore = true;
      currentPage++;
    });
    await _fetchUsers(page: currentPage, isInitialLoad: false);
  }

  Future<void> _fetchUsers({
    required int page,
    required bool isInitialLoad,
  }) async {
    final url = 'https://reqres.in/api/users?page=$page';
    final headers = {
      'Content-Type': 'application/json',
      'x-api-key': 'reqres_cdf85bf1a6054770bc8ee7f4bbe2ba34',
    };
    try {
      VolleyHelper.instance.makeGetRequest(
        endpoint: url,
        headers: headers,
        callback: (result, error) async {
          if (!mounted) return;
          if (isInitialLoad) {
            setState(() => isLoading = false);
          } else {
            setState(() => isLoadingMore = false);
          }
          if (error != null || result == null) {
            _showError(error ?? "Failed to load users");
            if (isInitialLoad) await _loadFromDB();
            return;
          }
          final data = result['data'];
          final totalPagesFromApi = result['total_pages'] ?? 1;
          setState(() {
            totalPages = totalPagesFromApi;
            hasMorePages = page < totalPagesFromApi;
            if (isInitialLoad) {
              users = data;
            } else {
              users.addAll(data);
            }
          });
          _showMessage(
            "Loaded ${data.length} more users (Total: ${users.length})",
          );
          if (!hasMorePages) {
            await _saveUsersToDB(users);
            _showMessage("All ${users.length} users saved for offline use");
          }
        },
      );
    } catch (e) {
      setState(() {
        if (isInitialLoad) {
          isLoading = false;
        } else {
          isLoadingMore = false;
        }
      });
      _showError(e.toString());
      if (isInitialLoad) await _loadFromDB();
    }
  }

  Future<void> _saveUsersToDB(List allUsers) async {
    await DBHelper.instance.clearUsers();
    for (var user in allUsers) {
      final String fullName = "${user['first_name']} ${user['last_name']}"
          .trim();
      await DBHelper.instance.insertUser({
        'name': fullName,
        'job': user['job'] ?? 'No job',
      });
    }
  }

  Future<void> _addMember(String name, String job) async {
    if (name.trim().isEmpty || job.trim().isEmpty) {
      _showError("Name and Job are required");
      return;
    }
    if (!isOnline) {
      try {
        final newUser = {'name': name.trim(), 'job': job.trim()};
        await DBHelper.instance.insertUser(newUser);
        setState(() => users.insert(0, newUser));
        _showMessage("User saved offline. Will sync when online.");
      } catch (e) {
        _showError("Failed to save offline: $e");
      }
      return;
    }
    setState(() => isLoading = true);
    const url = 'https://reqres.in/api/users';
    final body = {'name': name.trim(), 'job': job.trim()};
    final headers = {
      'Content-Type': 'application/json',
      'x-api-key': 'reqres_cdf85bf1a6054770bc8ee7f4bbe2ba34',
    };
    try {
      VolleyHelper.instance.makePostRequest(
        endpoint: url,
        headers: headers,
        body: body,
        callback: (result, error) async {
          if (!mounted) return;
          setState(() => isLoading = false);
          if (error != null || result == null) {
            _showError("API failed, saving locally: $error");
            final newUser = {'name': name.trim(), 'job': job.trim()};
            await DBHelper.instance.insertUser(newUser);
            setState(() => users.insert(0, newUser));
            return;
          }
          List<String> nameParts = name.trim().split(' ');
          String firstName = nameParts[0];
          String lastName = nameParts.length > 1
              ? nameParts.sublist(1).join(' ')
              : '';
          final newUser = {
            'id': result['id'],
            'first_name': firstName,
            'last_name': lastName,
            'email':
                '${firstName.toLowerCase()}.${lastName.toLowerCase()}@example.com',
            'avatar': 'https://i.pravatar.cc/150?u=${result['id']}',
            'job': job.trim(),
          };
          setState(() => users.insert(0, newUser));
          await DBHelper.instance.insertUser({
            'name': name.trim(),
            'job': job.trim(),
          });
          _showMessage("User '${result['name']}' added successfully!");
        },
      );
    } catch (e) {
      setState(() => isLoading = false);
      _showError("Exception: $e");
    }
  }

  // ── UI ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.navyDark,
      elevation: 0,
      toolbarHeight: 68,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Directory',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.45),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Users',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: _StatusBadge(isOnline: isOnline),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.navyDark,
        ),
      );
    }

    if (users.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _refreshUsers,
      color: AppColors.navyDark,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(top: 16, bottom: 100),
        itemCount: users.length + 1,
        itemBuilder: (context, index) {
          if (index == users.length) {
            return _buildListFooter();
          }
          return _buildUserTile(index, users[index]);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.navyDark.withOpacity(0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOnline ? Icons.people_outline_rounded : Icons.wifi_off_rounded,
              size: 32,
              color: AppColors.navyDark.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isOnline ? 'No users found' : 'No offline data available',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isOnline
                ? 'Tap retry to load users from the server.'
                : 'Connect to the internet to load users.',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          if (isOnline) ...[
            const SizedBox(height: 24),
            _OutlineButton(
              label: 'Retry',
              icon: Icons.refresh_rounded,
              onTap: _loadUsers,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUserTile(int index, dynamic user) {
    final bool isOnlineUser = isOnline && user.containsKey('first_name');
    final String displayName = isOnlineUser
        ? "${user['first_name'] ?? ''} ${user['last_name'] ?? ''}".trim()
        : user['name'] ?? '';
    final String subtitle = isOnlineUser
        ? (user['email'] ?? '')
        : (user['job'] ?? 'No job');
    final String jobLabel = user['job'] ?? 'No job';
    final String initials = displayName.isNotEmpty
        ? displayName
              .trim()
              .split(' ')
              .where((w) => w.isNotEmpty)
              .take(2)
              .map((w) => w[0].toUpperCase())
              .join()
        : '?';

    final int colorIdx = index % AppColors.avatarBgs.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => MovieListPage()),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider, width: 1),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Avatar
                _Avatar(
                  initials: initials,
                  avatarUrl: isOnlineUser ? user['avatar'] : null,
                  bgColor: AppColors.avatarBgs[colorIdx],
                  fgColor: AppColors.avatarFgs[colorIdx],
                ),
                const SizedBox(width: 14),
                // Name + subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Job chip or offline badge
                if (isOnlineUser)
                  _JobChip(label: jobLabel)
                else
                  const Icon(
                    Icons.offline_bolt_rounded,
                    size: 18,
                    color: Color(0xFFEF9F27),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListFooter() {
    if (hasMorePages && isOnline) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: isLoadingMore
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.navyDark,
                    ),
                  ),
                ),
              )
            : _OutlineButton(
                label: 'Load 10 more users',
                icon: Icons.expand_more_rounded,
                onTap: _loadMoreUsers,
                fullWidth: true,
              ),
      );
    } else if (!hasMorePages && isOnline) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'All ${users.length} users loaded',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildFAB() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.fabBg,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyDark.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () {
            AddMemberBottomSheet.show(context, onAdd: _addMember);
          },
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFF1A3D2E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.offlineRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final bool isOnline;
  const _StatusBadge({required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isOnline
            ? AppColors.onlineGreenBg.withOpacity(0.15)
            : AppColors.offlineRedBg.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOnline
              ? AppColors.onlineGreen.withOpacity(0.4)
              : AppColors.offlineRed.withOpacity(0.4),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isOnline ? AppColors.onlineGreen : AppColors.offlineRed,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            isOnline ? 'Online' : 'Offline',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isOnline ? AppColors.onlineGreen : AppColors.offlineRed,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String initials;
  final String? avatarUrl;
  final Color bgColor;
  final Color fgColor;

  const _Avatar({
    required this.initials,
    required this.bgColor,
    required this.fgColor,
    this.avatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: avatarUrl != null && avatarUrl!.isNotEmpty
          ? Image.network(
              avatarUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  _InitialsView(initials: initials, fgColor: fgColor),
            )
          : _InitialsView(initials: initials, fgColor: fgColor),
    );
  }
}

class _InitialsView extends StatelessWidget {
  final String initials;
  final Color fgColor;
  const _InitialsView({required this.initials, required this.fgColor});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: fgColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _JobChip extends StatelessWidget {
  final String label;
  const _JobChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider, width: 0.8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _OutlineButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool fullWidth;

  const _OutlineButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  State<_OutlineButton> createState() => _OutlineButtonState();
}

class _OutlineButtonState extends State<_OutlineButton> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.fullWidth ? double.infinity : null,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider, width: 1),
            ),
            child: Row(
              mainAxisSize: widget.fullWidth
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
