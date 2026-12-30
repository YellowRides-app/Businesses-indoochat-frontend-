import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../state/accounts.dart';
import '../../state/app_state.dart';
import '../onboarding/phone_login_screen.dart';

/// "+" on Settings: the accounts on this phone, and "Add another account".
Future<void> showAccounts(BuildContext context) async {
  final accounts = context.read<Accounts>();
  final picked = await showAppSheet<Object>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(tr('Accounts'), style: AppText.titleLg),
          ),
          for (final a in accounts.all.where((a) => a.loggedIn))
            ListTile(
              leading: BusinessLogo(path: a.profile?.logoPath, size: 42),
              title: Text(a.profile?.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.labelLg.copyWith(fontSize: 15)),
              subtitle: Text(a.profile?.phone ?? a.phone, style: AppText.sub),
              trailing: a == accounts.current ? Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
              onTap: () => Navigator.pop(ctx, a),
            ),
          ListTile(
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
              child: Icon(Icons.add_rounded, color: AppColors.primary),
            ),
            title: Text(tr('Add another account'), style: AppText.labelLg.copyWith(fontSize: 15, color: AppColors.primary)),
            subtitle: Text(tr('Its chats, catalog and settings stay separate'), style: AppText.sub),
            onTap: () => Navigator.pop(ctx, 'add'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (picked == 'add') accounts.add();
  if (picked is AppState) accounts.switchTo(picked);
}

/// Asks first, then logs this account out.
Future<void> askLogOut(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(tr('Log out')),
      content: Text(tr('To come back, log in with your number and a new code.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr('Log out'), style: TextStyle(color: AppColors.destructive)),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) logOut(context);
}

/// Logs this account out: another account on the phone opens, or the login page when there is none.
void logOut(BuildContext context) {
  if (context.read<Accounts>().leaveCurrent()) return;
  context.read<AppState>().logout();
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const PhoneLoginScreen()), (_) => false);
}
