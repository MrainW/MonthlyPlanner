import { readFileSync, writeFileSync } from 'node:fs';
import { createPrivateKey, createPublicKey, createHash, sign, verify } from 'node:crypto';

const dir = 'build/windows-release';
const version = process.argv[2];
if (!/^\d+\.\d+\.\d+$/.test(version)) throw Error('Invalid version');
const hash = createHash('sha256').update(readFileSync(dir + '/MonthlyPlanner-Windows-x64.exe')).digest('hex');
const message = Buffer.from('MonthlyPlanner/windows-x64\n' + version + '\n' + hash + '\n');
const key = createPrivateKey(Buffer.from(process.env.WINDOWS_UPDATE_KEY, 'base64'));
const publicKey = createPublicKey({
  key: Buffer.from(readFileSync('windows/update-public.txt', 'utf8'), 'base64'),
  format: 'der', type: 'spki'
});
const signature = sign('sha256', message, {key, dsaEncoding:'ieee-p1363'});
if (!verify('sha256', message, {key:publicKey, dsaEncoding:'ieee-p1363'}, signature))
  throw Error('Windows signing key does not match the app');
writeFileSync(dir + '/windows-x64.json', JSON.stringify({
  Version:version, Hash:hash, Signature:signature.toString('base64')
}));
