// Usage: node packaging/make_web_clip.cjs https://your-host/game/ [output.mobileconfig]
const { writeFileSync } = require('node:fs');
const { resolve } = require('node:path');

function makeProfile(address, icon) {
  const url = new URL(address);
  if (url.protocol !== 'https:' || url.username || url.password || !url.hostname || ['localhost', '127.0.0.1', '[::1]'].includes(url.hostname)) {
    throw new Error('请指定 iPhone 可以访问的 HTTPS 游戏网址，不要使用本机回环地址或带密码的链接。');
  }
  const href = url.href.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
  return `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>PayloadType</key><string>Configuration</string>
  <key>PayloadVersion</key><integer>1</integer>
  <key>PayloadIdentifier</key><string>game.elementalexpanse.demo.web</string>
  <key>PayloadUUID</key><string>105BBA49-9963-4228-96F7-A6D2359049F6</string>
  <key>PayloadDisplayName</key><string>五行边境 · 试玩入口</string>
  <key>PayloadDescription</key><string>在主屏幕添加五行边境试玩图标。只添加网页入口，不配置设备管理。</string>
  <key>PayloadContent</key><array><dict>
    <key>PayloadType</key><string>com.apple.webClip.managed</string>
    <key>PayloadVersion</key><integer>1</integer>
    <key>PayloadIdentifier</key><string>game.elementalexpanse.demo.web.clip</string>
    <key>PayloadUUID</key><string>3765C73C-A62D-4754-AC3C-4B28C23F1633</string>
    <key>PayloadDisplayName</key><string>五行边境</string>
    <key>Label</key><string>五行边境</string>
    <key>URL</key><string>${href}</string>
    <key>Icon</key><data>${icon}</data>
    <key>Precomposed</key><true/>
    <key>FullScreen</key><true/>
    <key>IsRemovable</key><true/>
  </dict></array>
</dict></plist>
`;
}

if (require.main === module) {
  try {
    const file = resolve(process.argv[3] || 'build/ElementalExpanse.mobileconfig');
    const icon = require('node:fs').readFileSync(resolve(__dirname,'../build/web/index.apple-touch-icon.png')).toString('base64');
    writeFileSync(file, makeProfile(process.argv[2], icon), 'utf8');
    console.log(file);
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
module.exports = { makeProfile };
