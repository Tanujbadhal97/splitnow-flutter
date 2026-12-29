import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../services/platform_intent.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

/// Shared Join Group / Scan QR bottom sheet with both live Camera scan
/// and Gallery image QR scan, plus manual invite code / link entry.
/// Returns true if the user successfully joined a group.
Future<bool> openSplitNowJoinSheet(
  BuildContext context, {
  required SplitNowStore store,
}) async {
  final s = S(store.lang);
  final codeCtrl = TextEditingController();
  bool joining = false;
  bool joined = false;
  String inlineError = '';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> handleScanResult(QrScanResult scan) async {
          if (!ctx.mounted || scan.cancelled) return;
          if (scan.error != null) {
            final msg = scan.error!.toLowerCase().contains('no qr code')
                ? s.noQrInImage
                : scan.error!;
            setModalState(() => inlineError = msg);
            return;
          }
          final scanned = (scan.value ?? '').trim();
          final extracted = extractInviteCode(scanned);
          codeCtrl.text = extracted.isNotEmpty ? extracted : scanned;
          if (codeCtrl.text.trim().isEmpty) {
            setModalState(() => inlineError = s.msgNeedInviteCode);
            return;
          }
          setModalState(() {
            joining = true;
            inlineError = '';
          });
          try {
            final err = await store.joinGroupByCode(codeCtrl.text);
            if (!ctx.mounted) return;
            if (err != null) {
              setModalState(() => inlineError = err);
            } else {
              joined = true;
              Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(s.msgJoinedGroup)),
                );
              }
            }
          } catch (e) {
            if (ctx.mounted) {
              setModalState(() => inlineError = friendlyErrorMessage(e, hi: store.isHi));
            }
          } finally {
            if (ctx.mounted) {
              setModalState(() => joining = false);
            }
          }
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.joinGroup,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: s.cancel,
                    icon: const Icon(Icons.close_rounded, color: SplitNowColors.muted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                s.scanOrPasteHint,
                style: const TextStyle(color: SplitNowColors.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SplitNowColors.mint,
                        foregroundColor: const Color(0xFF06231C),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: joining
                          ? null
                          : () async {
                              final scan = await PlatformIntent.scanQr();
                              await handleScanResult(scan);
                            },
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                      label: Text(
                        s.scanCamera,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SplitNowColors.primaryLight,
                        side: BorderSide(color: SplitNowColors.primaryLight.withValues(alpha: 0.6)),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: joining
                          ? null
                          : () async {
                              final scan = await PlatformIntent.scanQrFromGallery();
                              await handleScanResult(scan);
                            },
                      icon: const Icon(Icons.photo_library_outlined, size: 19),
                      label: Text(
                        s.scanGallery,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) {
                  if (inlineError.isNotEmpty) setModalState(() => inlineError = '');
                },
                decoration: InputDecoration(hintText: s.enterInviteCode),
              ),
              if (inlineError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SplitNowColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    inlineError,
                    style: const TextStyle(
                      color: SplitNowColors.amber,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: joining
                    ? null
                    : () async {
                        if (codeCtrl.text.trim().isEmpty) {
                          setModalState(() => inlineError = s.msgNeedInviteCode);
                          return;
                        }
                        setModalState(() {
                          joining = true;
                          inlineError = '';
                        });
                        try {
                          final err = await store.joinGroupByCode(codeCtrl.text);
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() => inlineError = err);
                          } else {
                            joined = true;
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.msgJoinedGroup)),
                              );
                            }
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setModalState(() => inlineError = friendlyErrorMessage(e, hi: store.isHi));
                          }
                        } finally {
                          if (ctx.mounted) {
                            setModalState(() => joining = false);
                          }
                        }
                      },
                child: joining
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Text(s.joinGroup),
              ),
            ],
          ),
        );
      },
    ),
  );
  codeCtrl.dispose();
  return joined;
}
