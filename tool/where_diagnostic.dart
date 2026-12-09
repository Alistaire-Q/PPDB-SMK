import 'dart:io';

void main() {
  final result = Process.runSync('where', ['aapt']);
  print('exit: ${result.exitCode}');
  print('stdout: ${result.stdout}');
  print('stderr: ${result.stderr}');
  print('ANDROID_HOME: ${Platform.environment['ANDROID_HOME']}');
  print('ANDROID_SDK_ROOT: ${Platform.environment['ANDROID_SDK_ROOT']}');
}
