const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

// Android icon sizes
const sizes = {
  'mipmap-mdpi': 48,
  'mipmap-hdpi': 72,
  'mipmap-xhdpi': 96,
  'mipmap-xxhdpi': 144,
  'mipmap-xxxhdpi': 192,
};

const resDir = path.join(__dirname, 'android', 'app', 'src', 'main', 'res');

// Use sharp or canvas to convert - but we don't have them
// Instead, create a simple HTML-based approach using puppeteer-like
// Or just use flutter_launcher_icons package

// pubspec.yaml에 flutter_launcher_icons 추가
const pubspec = fs.readFileSync(path.join(__dirname, 'pubspec.yaml'), 'utf8');
if (!pubspec.includes('flutter_launcher_icons')) {
  const updated = pubspec.replace(
    'dev_dependencies:',
    `dev_dependencies:\n  flutter_launcher_icons: ^0.14.1`
  );
  fs.writeFileSync(path.join(__dirname, 'pubspec.yaml'), updated, 'utf8');
  console.log('Added flutter_launcher_icons to pubspec.yaml');
}

// flutter_launcher_icons.yaml 생성
const config = `flutter_launcher_icons:
  android: true
  ios: false
  image_path: "icon.png"
  adaptive_icon_background: "#064E3B"
  adaptive_icon_foreground: "icon.png"
`;
fs.writeFileSync(path.join(__dirname, 'flutter_launcher_icons.yaml'), config, 'utf8');
console.log('Created flutter_launcher_icons.yaml');
console.log('Now run: flutter pub get && dart run flutter_launcher_icons');
