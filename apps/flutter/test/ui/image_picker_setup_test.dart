import 'package:c001apk_flutter/utils/image_picker_setup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

void main() {
  test('enables the Android system photo picker', () {
    final original = ImagePickerPlatform.instance;
    final android = ImagePickerAndroid();
    ImagePickerPlatform.instance = android;
    addTearDown(() => ImagePickerPlatform.instance = original);

    configureSystemPhotoPicker();

    expect(android.useAndroidPhotoPicker, isTrue);
  });
}
