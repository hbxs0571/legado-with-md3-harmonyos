/**
 * 关联类型识别的具体容器。
 *
 * 上游 `OnLineImportActivity.kt:88-105` 在拿到响应文本后调
 * `viewModel.determineType(url)`，容器内部用 `AssociationRuleType` 识别类型再把文本交给
 * 对应的 Import 容器。识别逻辑本身已经在 `BaseAssociationViewModel.detect(text)` 里
 * （逐条对齐上游 `AssociationViewModel.detect`：按 `bookSourceUrl` / `sourceUrl` /
 * `pattern` / `themeName` / `showRule` / `name+rule` / `name+url` 的先后顺序判定）。
 *
 * 本地 `BaseAssociationViewModel` 是抽象类，`detect` 只依赖静态解析、没有实例状态，
 * 所以这里给一个空实现的具体类供页面实例化调用，不复制识别逻辑。
 */
import { BaseAssociationViewModel } from './BaseAssociationViewModel';

export class AssociationDetectViewModel extends BaseAssociationViewModel {
}
