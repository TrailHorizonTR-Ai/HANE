// Windows dosya/klasör pencereleri (ek paket gerektirmez; PowerShell kullanır).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

const _pre = r"[Console]::OutputEncoding=[System.Text.Encoding]::UTF8; "
    r"Add-Type -AssemblyName System.Windows.Forms; "
    r"$o=New-Object System.Windows.Forms.Form -Property @{TopMost=$true;ShowInTaskbar=$false;StartPosition='CenterScreen'}; ";

String _q(String s) => "'${s.replaceAll("'", "''")}'";

Future<String?> _run(String script) async {
  if (kIsWeb || !Platform.isWindows) return null;
  try {
    final r = await Process.run(
      'powershell.exe',
      ['-NoProfile', '-NonInteractive', '-STA', '-ExecutionPolicy', 'Bypass', '-Command', _pre + script],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    final out = (r.stdout as String).trim();
    return out.isEmpty ? null : out.split(RegExp(r'\r?\n')).last.trim();
  } catch (_) {
    return null;
  }
}

Future<String?> pickFolder(String description, {String? start}) => _run(
      r"$d=New-Object System.Windows.Forms.FolderBrowserDialog; "
      "\$d.Description=${_q(description)}; "
      r"$d.ShowNewFolderButton=$true; "
      "${start != null ? '\$d.SelectedPath=${_q(start)}; ' : ''}"
      r"if($d.ShowDialog($o) -eq [System.Windows.Forms.DialogResult]::OK){ $d.SelectedPath }",
    );

Future<String?> openJsonFile(String title) => _run(
      r"$d=New-Object System.Windows.Forms.OpenFileDialog; "
      "\$d.Title=${_q(title)}; "
      r"$d.Filter='JSON (*.json)|*.json|Tüm dosyalar (*.*)|*.*'; "
      r"if($d.ShowDialog($o) -eq [System.Windows.Forms.DialogResult]::OK){ $d.FileName }",
    );

Future<String?> saveJsonFile(String title, String fileName) => _run(
      r"$d=New-Object System.Windows.Forms.SaveFileDialog; "
      "\$d.Title=${_q(title)}; \$d.FileName=${_q(fileName)}; "
      r"$d.Filter='JSON (*.json)|*.json'; $d.DefaultExt='json'; "
      r"$d.InitialDirectory=[Environment]::GetFolderPath('MyDocuments'); "
      r"if($d.ShowDialog($o) -eq [System.Windows.Forms.DialogResult]::OK){ $d.FileName }",
    );

Future<void> openInExplorer(String path) async {
  if (kIsWeb || !Platform.isWindows) return;
  try {
    await Process.start('explorer.exe', [path], mode: ProcessStartMode.detached);
  } catch (_) {}
}

Future<String?> openBordroFile({String title = 'Bordro fotoğrafını ya da PDF dosyasını seç'}) => _run(
      r"$d=New-Object System.Windows.Forms.OpenFileDialog; "
      "\$d.Title=${_q(title)}; "
      r"$d.Filter='Fotoğraf veya PDF (*.pdf;*.jpg;*.jpeg;*.png;*.heic;*.bmp;*.tif)|*.pdf;*.jpg;*.jpeg;*.png;*.heic;*.bmp;*.tif;*.tiff|Tüm dosyalar (*.*)|*.*'; "
      r"if($d.ShowDialog($o) -eq [System.Windows.Forms.DialogResult]::OK){ $d.FileName }",
    );

Future<String?> savePdfFile(String fileName) => _run(
      r"$d=New-Object System.Windows.Forms.SaveFileDialog; "
      r"$d.Title='Raporu kaydet'; "
      "\$d.FileName=${_q(fileName)}; "
      r"$d.Filter='PDF (*.pdf)|*.pdf'; $d.DefaultExt='pdf'; "
      r"$d.InitialDirectory=[Environment]::GetFolderPath('MyDocuments'); "
      r"if($d.ShowDialog($o) -eq [System.Windows.Forms.DialogResult]::OK){ $d.FileName }",
    );
