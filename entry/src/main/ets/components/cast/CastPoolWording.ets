import { CastGroupRow } from '../../reader/cast/CastPoolModels';

/**
 * 池树列表的文案包，对应上游 `ui/book/readaloud/cast/CastPoolWidgets.kt` 里的
 * `CastPoolWording` 接口与它的两个实现 `VoicePoolWording` / `BgmPoolWording`。
 *
 * 上游把「角色声音池」和「背景音乐池」做成同一套 `PoolTreeList` + `CastPoolCard`
 * + `GroupHeader`，只有文案不同；本地照这个结构抽一个文案包，两页共用同一个列表组件，
 * 避免出现两份会长歪的复制品。
 *
 * `hasMembers = false` 的场景（上游正则角色页）不画成员计数与展开箭头，整行点开是编辑。
 */
export interface CastPoolWording {
  /** 池列表搜索框提示语。 */
  searchPoolHint: string;
  /** 池内成员搜索框提示语。 */
  searchMemberHint: string;
  /** 展开区「添加成员」按钮的无障碍文案。 */
  addMember: string;
  /** 成员行尾「移出」按钮的无障碍文案。 */
  removeMember: string;
  /** 池内还没有成员时的空态文案。 */
  noMembers: string;
  /** 编辑池弹层里池名字段的占位符。 */
  poolField: string;
  /** 弹层标题：新建池。 */
  createPool: string;
  /** 弹层标题：编辑池。 */
  editPool: string;
  /** 删除池的确认标题。 */
  deletePool: string;
  /** 删除池的确认正文，`%1$s` 处填池名。 */
  deletePoolConfirm: string;
  /** 添加成员弹层的标题。 */
  pickerTitle: string;
  /** 这个池类型是否带成员（声音池带、正则角色不带）。 */
  hasMembers: boolean;
}

/** 上游 `VoicePoolWording`，中文串取自 `values-zh-rCN/strings.xml`。 */
export const VOICE_POOL_WORDING: CastPoolWording = {
  searchPoolHint: '搜索声音池或分组',
  searchMemberHint: '搜索音色',
  addMember: '添加音色',
  removeMember: '移出声音池',
  noMembers: '池内还没有音色，点 + 添加。',
  poolField: '声音池名称',
  createPool: '新建声音池',
  editPool: '编辑声音池',
  deletePool: '删除声音池',
  deletePoolConfirm: '删除「%1$s」？其音色成员关系将一并移除（音色本身保留）。',
  pickerTitle: '添加音色',
  hasMembers: true
};

/** 上游 `BgmPoolWording`。 */
export const BGM_POOL_WORDING: CastPoolWording = {
  searchPoolHint: '搜索音乐池或分组',
  searchMemberHint: '搜索配乐',
  addMember: '添加配乐',
  removeMember: '移出音乐池',
  noMembers: '池内还没有配乐，点 + 添加。',
  poolField: '音乐池名称',
  createPool: '新建背景音乐池',
  editPool: '编辑背景音乐池',
  deletePool: '删除背景音乐池',
  deletePoolConfirm: '删除「%1$s」？池内配乐会留在配乐库里。',
  pickerTitle: '添加配乐',
  hasMembers: true
};

/** 上游 `INDENT`：全角空格，半角在 Text 里会被压缩成看不出的缩进。 */
const INDENT: string = '　';

/**
 * 上游 `castGroupOptions(groups)`：分组下拉候选，首项固定「未分组」，其余按层级缩进。
 * 返回 `key` = 分组 id（未分组是空串）、`title` = 带缩进的名字。
 */
export interface CastGroupOption {
  key: string;
  title: string;
}

export function castGroupOptions(groups: CastGroupRow[]): CastGroupOption[] {
  const options: CastGroupOption[] = [{ key: '', title: '未分组' }];
  for (let index = 0; index < groups.length; index++) {
    const group = groups[index];
    if (group === undefined) {
      continue;
    }
    let indent = '';
    for (let depth = 0; depth < group.depth; depth++) {
      indent += INDENT;
    }
    options.push({ key: group.id, title: `${indent}${group.name}` });
  }
  return options;
}

/** 把 `deletePoolConfirm` 里的 `%1$s` 换成池名。 */
export function castPoolConfirmText(template: string, poolName: string): string {
  return template.replace('%1$s', poolName);
}
