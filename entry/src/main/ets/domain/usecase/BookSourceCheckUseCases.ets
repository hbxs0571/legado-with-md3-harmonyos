/**
 * 由上游 `app/src/main/java/io/legado/app/domain/usecase/BookSourceCheckUseCases.kt` 逐条转换。
 *
 * 上游全文（8 行，一个类）：
 * ```
 * class StartBookSourceCheckUseCase(private val gateway: BookSourceCheckGateway) {
 *     suspend operator fun invoke(sourceIds: Set<String>, keyword: String) =
 *         gateway.check(sourceIds, keyword)
 * }
 * ```
 * `suspend operator fun invoke` → `execute(...): Promise<void>`；`Set<String>` → `string[]`
 * （本地网关签名就是数组，且调用方都按数组传）。
 */

import { BookSourceCheckGateway } from '../gateway/BookSourceCheckGateway';

export class StartBookSourceCheckUseCase {
  private readonly gateway: BookSourceCheckGateway;

  constructor(gateway: BookSourceCheckGateway) {
    this.gateway = gateway;
  }

  async execute(sourceIds: string[], keyword: string): Promise<void> {
    await this.gateway.check(sourceIds, keyword);
  }
}
