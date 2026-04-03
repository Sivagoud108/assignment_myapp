import 'package:assignment/appcolors/appcolors.dart';
import 'package:flutter/material.dart';

// ── Sub-widgets ────────────────────────────────────────────────────────────────
class StatusBadge extends StatefulWidget {
  final bool isOnline;
  const StatusBadge({super.key, required this.isOnline});

  @override
  State<StatusBadge> createState() => _StatusBadgeState();
}

class _StatusBadgeState extends State<StatusBadge> {
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: widget.isOnline
            ? AppColors.onlineGreenBg.withOpacity(0.15)
            : AppColors.offlineRedBg.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.isOnline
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
              color: widget.isOnline
                  ? AppColors.onlineGreen
                  : AppColors.offlineRed,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            widget.isOnline ? 'Online' : 'Offline',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: widget.isOnline
                  ? AppColors.onlineGreen
                  : AppColors.offlineRed,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
