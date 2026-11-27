import launchSmokeTest from './LaunchSmoke.test';
import readerDomainTest from './ReaderDomain.test';
import readerAiTextTest from './ReaderAiText.test';
import readerAudioDownloadTest from './ReaderAudioDownload.test';
import changeSourceSettingsTest from './ChangeSourceSettings.test';
import playerMorphFramesTest from './PlayerMorphFrames.test';
import archiveImportTest from './ArchiveImport.test';
import sonicPitchTest from './SonicPitch.test';

export default function testsuite(): void {
  launchSmokeTest();
  readerDomainTest();
  readerAiTextTest();
  readerAudioDownloadTest();
  changeSourceSettingsTest();
  playerMorphFramesTest();
  archiveImportTest();
  sonicPitchTest();
}
