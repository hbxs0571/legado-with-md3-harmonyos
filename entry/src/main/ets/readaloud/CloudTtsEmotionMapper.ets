/**
 * 云 TTS 情绪映射，逐行对齐上游
 * app/src/main/java/io/legado/app/help/readaloud/playback/CloudTtsEmotionMapper.kt（93 行）。
 *
 * 各家对「情绪」的承载方式完全不同：
 * - OpenAI / Gemini 只有自然语言指令，只能把情绪翻成一句英文描述塞进 instructions；
 * - MiMo / Azure / 火山 有结构化 style 字段，直接给枚举值；
 * - 阿里云同样只有自然语言，但用中文指令；
 * - Amazon Polly 的神经音色不支持情绪，返回空。
 */
import { CloudTtsEmotionControl, CloudTtsProviderType } from '../model/CloudTtsModels';

/** 上游 `CloudTtsEmotionMapper.VERSION`：改动映射表时递增，便于排查缓存。 */
export const CLOUD_TTS_EMOTION_VERSION: string = 'emotion-control-v2';

/** 上游 SpeechEmotion 的九个值（Neutral 不产生任何控制）。 */
export enum CloudTtsEmotion {
  Neutral = 'neutral',
  Cheerful = 'cheerful',
  Sad = 'sad',
  Angry = 'angry',
  Fearful = 'fearful',
  Surprised = 'surprised',
  Disgusted = 'disgusted',
  Whispering = 'whispering',
  Calm = 'calm'
}

function emptyControl(): CloudTtsEmotionControl {
  return { style: '', instruction: '' };
}

function styleControl(style: string): CloudTtsEmotionControl {
  return { style: style, instruction: '' };
}

function instructionControl(instruction: string): CloudTtsEmotionControl {
  return { style: '', instruction: instruction };
}

/** OpenAI / Gemini：自然语言指令，逐字照抄上游。 */
function openAiLikeInstruction(emotion: CloudTtsEmotion): string {
  switch (emotion) {
    case CloudTtsEmotion.Cheerful:
      return 'Speak in a cheerful and lively tone.';
    case CloudTtsEmotion.Sad:
      return 'Speak in a sad and subdued tone.';
    case CloudTtsEmotion.Angry:
      return 'Speak with controlled anger and intensity.';
    case CloudTtsEmotion.Fearful:
      return 'Speak in a fearful and tense tone.';
    case CloudTtsEmotion.Surprised:
      return 'Speak with genuine surprise.';
    case CloudTtsEmotion.Disgusted:
      return 'Speak with clear disgust and displeasure.';
    case CloudTtsEmotion.Whispering:
      return 'Speak quietly, almost in a whisper.';
    case CloudTtsEmotion.Calm:
      return 'Speak in a calm and composed tone.';
    default:
      return '';
  }
}

/** MiMo：中文 style 值，逐字照抄上游（顺序与 MimoCloudTtsProvider.STYLES 一致）。 */
function mimoStyle(emotion: CloudTtsEmotion): string {
  switch (emotion) {
    case CloudTtsEmotion.Cheerful:
      return '开心';
    case CloudTtsEmotion.Sad:
      return '悲伤';
    case CloudTtsEmotion.Angry:
      return '愤怒';
    case CloudTtsEmotion.Fearful:
      return '恐惧';
    case CloudTtsEmotion.Surprised:
      return '惊讶';
    case CloudTtsEmotion.Disgusted:
      return '厌恶';
    case CloudTtsEmotion.Whispering:
      return '小声';
    case CloudTtsEmotion.Calm:
      return '平静';
    default:
      return '';
  }
}

/**
 * Azure：SSML 的 mstts:express-as style。
 * 注意 Surprised 映射成 excited、Disgusted 映射成 disgruntled —— 这是上游的原样映射，
 * Azure 的 style 枚举里没有 surprised / disgusted 这两个值。
 */
function azureStyle(emotion: CloudTtsEmotion): string {
  switch (emotion) {
    case CloudTtsEmotion.Cheerful:
      return 'cheerful';
    case CloudTtsEmotion.Sad:
      return 'sad';
    case CloudTtsEmotion.Angry:
      return 'angry';
    case CloudTtsEmotion.Fearful:
      return 'fearful';
    case CloudTtsEmotion.Surprised:
      return 'excited';
    case CloudTtsEmotion.Disgusted:
      return 'disgruntled';
    case CloudTtsEmotion.Whispering:
      return 'whispering';
    case CloudTtsEmotion.Calm:
      return 'calm';
    default:
      return '';
  }
}

/** 阿里云百炼：中文自然语言指令，逐字照抄上游。 */
function alibabaInstruction(emotion: CloudTtsEmotion): string {
  switch (emotion) {
    case CloudTtsEmotion.Cheerful:
      return '用开心、愉快的情绪朗读';
    case CloudTtsEmotion.Sad:
      return '用悲伤、低落的情绪朗读';
    case CloudTtsEmotion.Angry:
      return '用愤怒、强烈的情绪朗读';
    case CloudTtsEmotion.Fearful:
      return '用恐惧、紧张的情绪朗读';
    case CloudTtsEmotion.Surprised:
      return '用惊讶的情绪朗读';
    case CloudTtsEmotion.Disgusted:
      return '用厌恶、不满的情绪朗读';
    case CloudTtsEmotion.Whispering:
      return '压低声音，轻声朗读';
    case CloudTtsEmotion.Calm:
      return '用平静、从容的语气朗读';
    default:
      return '';
  }
}

/** 火山引擎：结构化 emotion 值；小声没有对应枚举，返回空串。 */
function volcengineStyle(emotion: CloudTtsEmotion): string {
  switch (emotion) {
    case CloudTtsEmotion.Cheerful:
      return 'happy';
    case CloudTtsEmotion.Sad:
      return 'sad';
    case CloudTtsEmotion.Angry:
      return 'angry';
    case CloudTtsEmotion.Fearful:
      return 'fear';
    case CloudTtsEmotion.Surprised:
      return 'surprise';
    case CloudTtsEmotion.Disgusted:
      return 'disgust';
    case CloudTtsEmotion.Whispering:
      return '';
    case CloudTtsEmotion.Calm:
      return 'neutral';
    default:
      return '';
  }
}

/**
 * 上游 `CloudTtsEmotionMapper.map(provider, emotionValue)`。
 * 情绪值先按枚举名解析（上游传的是 SpeechEmotion 的 name），认不出当 Neutral。
 */
export function mapCloudTtsEmotion(provider: CloudTtsProviderType,
  emotionValue: string): CloudTtsEmotionControl {
  const emotion: CloudTtsEmotion = parseEmotion(emotionValue);
  if (emotion === CloudTtsEmotion.Neutral) {
    return emptyControl();
  }
  switch (provider) {
    case CloudTtsProviderType.OpenAiSpeech:
    case CloudTtsProviderType.GeminiTts: {
      const instruction: string = openAiLikeInstruction(emotion);
      return instruction.length > 0 ? instructionControl(instruction) : emptyControl();
    }
    case CloudTtsProviderType.Mimo: {
      const style: string = mimoStyle(emotion);
      return style.length > 0 ? styleControl(style) : emptyControl();
    }
    case CloudTtsProviderType.AzureSpeech: {
      const style: string = azureStyle(emotion);
      return style.length > 0 ? styleControl(style) : emptyControl();
    }
    case CloudTtsProviderType.AlibabaCloud: {
      const instruction: string = alibabaInstruction(emotion);
      return instruction.length > 0 ? instructionControl(instruction) : emptyControl();
    }
    case CloudTtsProviderType.AwsPolly:
      // Polly 的神经音色没有情绪参数，上游同样返回空。
      return emptyControl();
    case CloudTtsProviderType.Volcengine: {
      const style: string = volcengineStyle(emotion);
      return style.length > 0 ? styleControl(style) : emptyControl();
    }
    default:
      return emptyControl();
  }
}

/** 情绪值解析：接受枚举名（大小写不敏感）与中文别名，认不出退 Neutral。 */
export function parseEmotion(value: string): CloudTtsEmotion {
  const text: string = value.trim().toLowerCase();
  if (text.length === 0) {
    return CloudTtsEmotion.Neutral;
  }
  switch (text) {
    case 'neutral':
    case '平静':
      return text === '平静' ? CloudTtsEmotion.Calm : CloudTtsEmotion.Neutral;
    case 'cheerful':
    case 'happy':
    case '开心':
      return CloudTtsEmotion.Cheerful;
    case 'sad':
    case '悲伤':
      return CloudTtsEmotion.Sad;
    case 'angry':
    case '愤怒':
      return CloudTtsEmotion.Angry;
    case 'fearful':
    case 'fear':
    case '恐惧':
      return CloudTtsEmotion.Fearful;
    case 'surprised':
    case 'surprise':
    case '惊讶':
      return CloudTtsEmotion.Surprised;
    case 'disgusted':
    case 'disgust':
    case '厌恶':
      return CloudTtsEmotion.Disgusted;
    case 'whispering':
    case '小声':
      return CloudTtsEmotion.Whispering;
    case 'calm':
      return CloudTtsEmotion.Calm;
    default:
      return CloudTtsEmotion.Neutral;
  }
}
