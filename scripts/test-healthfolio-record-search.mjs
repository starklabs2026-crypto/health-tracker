import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

const search = read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthFolioRecordSearch.swift');
const appModel = read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthFolioAppModel.swift');
const nativeApi = read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/NativeSupabaseAPI.swift');
const recordsView = read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/RecordsNativeView.swift');
const documentsScreen = read('apps/mobile/app/(tabs)/documents.tsx');

assert.match(search, /case \.prescription:[\s\S]*"prescription"[\s\S]*"rx"/);
assert.match(search, /ultrasound/);
assert.match(read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthRecordKind.swift'), /fromDocumentType/);
assert.match(read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthRecordKind.swift'), /resolved\(/);
assert.match(read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/DocumentDetailNativeView.swift'), /Save category/);
assert.match(read('apps/mobile/ios/HealthFolio/SwiftUIPrototype/RecordCard.swift'), /record\.category\.fullLabel/);
assert.match(appModel, /HealthFolioRecordSearch\.matches/);
assert.match(appModel, /scopedRecords\.filter/);
assert.match(nativeApi, /HealthRecordKind\.fromDocumentType/);
assert.match(recordsView, /Search records/);
assert.match(documentsScreen, /documentSearchText/);
assert.match(documentsScreen, /documentMatchesQuery/);

console.log('Prescription and record search regression checks passed.');
