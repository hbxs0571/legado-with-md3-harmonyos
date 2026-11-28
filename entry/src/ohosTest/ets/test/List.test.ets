import launchSmokeTest from './LaunchSmoke.test';
import readerDomainTest from './ReaderDomain.test';
import readerAiTextTest from './ReaderAiText.test';
import readerAudioDownloadTest from './ReaderAudioDownload.test';
import changeSourceSettingsTest from './ChangeSourceSettings.test';
import playerMorphFramesTest from './PlayerMorphFrames.test';
import archiveImportTest from './ArchiveImport.test';
import sonicPitchTest from './SonicPitch.test';
import htmlPurifyTest from './HtmlPurify.test';
import htmlPurifyChainTest from './HtmlPurifyChain.test';
import htmlStyledTextTest from './HtmlStyledText.test';
import htmlParagraphStyleTest from './HtmlParagraphStyle.test';
import inlineStyleRangesTest from './InlineStyleRanges.test';
import systemTtsFileSynthesizerTest from './SystemTtsFileSynthesizer.test';
import h20FlowingTextTest from './H20FlowingText.test';
import themeBackgroundOpacityTest from './ThemeBackgroundOpacity.test';
import streamReadAloudTest from './StreamReadAloud.test';

export default function testsuite(): void {
  launchSmokeTest();
  readerDomainTest();
  readerAiTextTest();
  readerAudioDownloadTest();
  changeSourceSettingsTest();
  playerMorphFramesTest();
  archiveImportTest();
  sonicPitchTest();
  htmlPurifyTest();
  htmlPurifyChainTest();
  htmlStyledTextTest();
  inlineStyleRangesTest();
  htmlParagraphStyleTest();
  systemTtsFileSynthesizerTest();
  h20FlowingTextTest();
  themeBackgroundOpacityTest();
  streamReadAloudTest();
}
