import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/organization/models/organization_model.dart';
import 'package:carenest/app/features/organization/repositories/organization_repository.dart';

/// The organization record for admin surfaces (Command Desk NDIA gating and
/// the setup checklist).
///
/// A missing orgId or a failed fetch yields null; callers must treat unknown
/// as "do not lock anything" and "step unknown" rather than as missing setup.
final adminOrganizationProvider = FutureProvider.autoDispose
    .family<Organization?, String>((ref, orgId) async {
      if (orgId.isEmpty) return null;
      try {
        return await ref
            .watch(organizationRepositoryProvider)
            .getOrganization(orgId);
      } catch (_) {
        return null;
      }
    });
