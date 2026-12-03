/**
 * `AiToolGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/domain/gateway/AiToolGateway.kt`。
 *
 * 上游 `appModule.kt` 把 `AiToolGateway` 绑到 `AiToolRepository`，三个方法逐个同名同义：
 * `availableTools()` / `requiresConfirmation(toolName)` / `execute(call)`。
 *
 * 唯一的形状差异：本地 `AiToolRepository.execute` 需要 `Context`（DAO 走 relationalStore），
 * 而接口照上游不带 Context，所以由这里从 `appContext()` 取。
 */
import { AiToolCall, AiToolDefinition, AiToolResult } from '../../model/AiAssistant';
import { AiToolGateway } from '../../domain/gateway/AiToolGateway';
import { appContext } from '../AppContext';
import { appContainer } from '../AppContainer';

export class AiToolGatewayImpl implements AiToolGateway {
  availableTools(): AiToolDefinition[] {
    return appContainer().aiTool.availableTools();
  }

  requiresConfirmation(toolName: string): boolean {
    return appContainer().aiTool.requiresConfirmation(toolName);
  }

  async execute(call: AiToolCall): Promise<AiToolResult> {
    return await appContainer().aiTool.execute(appContext(), call);
  }
}
