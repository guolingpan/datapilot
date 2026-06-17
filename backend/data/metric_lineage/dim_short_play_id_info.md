# dim.dim_short_play_id_info

## 业务说明

**定义**：短剧基础信息维度表，提供短剧属性、分类及标签等全景信息。

**使用场景**：数据分析师和业务运营使用，用于按短剧分类、标签、状态等维度进行多维数据分析和报表制作。


### 过滤条件含义

- `WHERE storey = 1` → 筛选一级分类


### 来源表作用

- `ods.ods_mg_short_play` — 提供短剧基础属性信息
- `ods.ods_mg_class` — 提供分类名称和层级信息
- `ods.ods_mg_short_play_class` — 提供短剧与分类的关联关系
- `ods.ods_mg_label` — 提供标签名称信息
- `ods.ods_mg_short_play_label` — 提供短剧与标签的关联关系
- `ods.ods_mg_short_play_language` — 提供短剧语言信息

---

文件：dim/dim_short_play_id_info.sql
层级：dim

## CTE 血缘

### CTE: mid

  [MAIN] `ods.ods_mg_class`  别名 `b`
    用到字段：parent_id, class_name, id, short_play_id, class_id, sort, create_time, update_time

  [MAIN] `ods.ods_mg_short_play_class`
    用到字段：short_play_id, class_id, sort, create_time, update_time

### CTE: short_class

  [MAIN] `mid`  别名 `a`
    用到字段：short_play_id, class_id, class_name, parent_id, id, storey

  [MAIN] `ods.ods_mg_class`
    用到字段：id, class_name, storey
    过滤条件：WHERE storey = 1

### CTE: label

  [MAIN] `ods.ods_mg_short_play_label`  别名 `a`
    用到字段：short_play_id, label_id

  [MAIN] `ods.ods_mg_label`  别名 `b`
    用到字段：label_name, id

## 最终 SELECT 血缘

  [MAIN] `ods.ods_mg_short_play`  别名 `t1`
    用到字段：ver, content_type, copyright, horizontal_cover_id, short_play_business, short_play_screenwriter, short_play_chief_editor_of, short_play_chief_editor_of_z, short_play_content_team, id, short_play_code, short_play_name, completion_status, release_status, total_episodes, recommend_content, summary, level, cover_id, create_by, update_by, un_lock_num, collect_num, update_episode, short_play_name_alias, short_play_type, is_use_subtitle, is_auth_agent, release_time, create_time, update_time, drama_update_time, origin_release_time, pub_time

  [LEFT] `short_class`  别名 `t2`
    用到字段：class_id, sub_class_id, class_name, sub_class_name, short_play_id
    JOIN ON：t1.id = t2.short_play_id

  [LEFT] 内联子查询 `l`
    来源表：ods.ods_mg_short_play_language

  [LEFT] `label`  别名 `v`
    用到字段：label_id, label_name, short_play_id
    JOIN ON：t1.id = v.short_play_id

  [LEFT] 内联子查询 `lg`
    来源表：ods.ods_mg_short_play_language

  [LEFT] 内联子查询 `sptn`
    来源表：ods.ods_sys_dict_data
    过滤条件：dict_type = 'short_play_type'

**全部来源表**：ods.ods_mg_class | ods.ods_mg_short_play_class | mid | ods.ods_mg_short_play_label | ods.ods_mg_label | ods.ods_mg_short_play | short_class | label