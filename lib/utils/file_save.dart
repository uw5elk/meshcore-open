import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import 'platform_info.dart';

/// Saves a file received over the mesh: a save dialog on desktop, the share
/// sheet elsewhere. [name] must already be sanitized (the transfer protocol
/// does that when it parses the OFFER). Returns false on failure; a cancelled
/// dialog is not one.
Future<bool> saveReceivedFile(
  Uint8List data,
  String name, {
  Rect? sharePositionOrigin,
}) async {
  final file = XFile.fromData(
    data,
    mimeType: 'application/octet-stream',
    name: name,
  );
  try {
    if (PlatformInfo.isDesktop) {
      final location = await getSaveLocation(suggestedName: name);
      if (location != null) await file.saveTo(location.path);
      return true;
    }
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [name],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status != ShareResultStatus.unavailable;
  } catch (e) {
    debugPrint('file save failed: $e');
    return false;
  }
}

/// Saves [text] as [fileName]: a download on web, a save dialog on desktop
/// (share_plus cannot share files on Linux), and the share sheet on phones
/// (which have no save dialog).
///
/// Returns where the file went (the chosen path on desktop, [fileName]
/// elsewhere), or null when the user cancels. Errors are thrown.
Future<String?> saveTextFile(
  String text, {
  required String fileName,
  required String mimeType,
  required XTypeGroup typeGroup,
  String? shareText,
  String? subject,
  Rect? sharePositionOrigin,
}) async {
  final file = XFile.fromData(
    utf8.encode(text),
    name: fileName,
    mimeType: mimeType,
  );
  if (PlatformInfo.isWeb) {
    await file.saveTo(fileName);
    return fileName;
  }
  if (PlatformInfo.isDesktop) {
    final location = await getSaveLocation(
      suggestedName: fileName,
      acceptedTypeGroups: [typeGroup],
    );
    if (location == null) return null;
    await file.saveTo(location.path);
    return location.path;
  }
  final result = await SharePlus.instance.share(
    ShareParams(
      text: shareText,
      subject: subject,
      files: [file],
      fileNameOverrides: [fileName],
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
  return result.status == ShareResultStatus.dismissed ? null : fileName;
}
