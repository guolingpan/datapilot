insert overwrite  dim.dim_short_play_id_info
with mid as (
    select a.short_play_id ,
     a.class_id, -- 二级分类id
     b.parent_id,-- 一级分类id
     b.class_name -- 二级分类名称
    from (
    select short_play_id,class_id ,sort,create_time ,update_time
    from  ods.ods_mg_short_play_class
    -- where short_play_id=4277
    -- --------取每部剧最新的分类id ---------------
    qualify row_number()over(partition by short_play_id order by update_time desc ,sort desc ) =1
    ) a
inner join ods.ods_mg_class b on a.class_id=b.id -- 通过分类层级表 关联获取每部剧的分类名称和一级分类id
),short_class as (
    select  a.short_play_id,
        if(a.parent_id =-1,'',a.parent_id) as class_id,   -- 一级分类id
        b.class_name ,   -- 一级分类名称
        a.class_id as sub_class_id,-- 二级分类id
        a.class_name as sub_class_name -- 二级分类名称
    from mid a
left join  --  筛选一级类目的id及名称
(   select id ,class_name from ods.ods_mg_class where storey=1) b  -- 获取一级类目信息
on a.parent_id=b.id
order  by 1
 ) ,
   -- ----------获取剧的标签id 、标签名称，一部剧会有多个标签,以数组的形式存放
 label as (
 select  short_play_id,
   array_agg_distinct(label_id ORDER BY label_name ASC)as label_id,
   array_agg_distinct(label_name ORDER BY label_name ASC) as label_name
 from  (
  select  a.short_play_id, a.label_id,b.label_name
  from  ods.ods_mg_short_play_label  a
  left join
  ods.ods_mg_label b
  on a.label_id =b.id
) a
group by 1
order by 1
)

 
select
t1.id                            as     short_play_id              ,    -- 自增的主键id，物理意义上的short_play_id
t1.short_play_code               as     short_play_code            ,
t1.short_play_name               as     short_play_name            ,
l.language_code                  as       language_code              ,
l.language_name                  as      language_name              ,
lg.fst_language_code,
lg.fst_language_name,
t1.completion_status             as     completion_status          ,
t1.release_status                as     release_status             ,
t1.total_episodes                as     total_episodes             ,
-- t1.like_count                    as     like_count                 ,
t1.recommend_content             as     recommend_content          ,
t1.summary                       as     summary                    ,
t1.level                         as     level                      ,
hours_add(t1.release_time, 8)   as     release_time               ,
t1.cover_id                      as     cover_id                   ,
t1.create_by                     as     create_by                  ,
hours_add(t1.create_time, 8)                   as     create_time                ,
t1.update_by                     as     update_by                  ,
hours_add(t1.update_time, 8)                   as     update_time                ,
-- t1.remark                        as     remark                     ,
t1.un_lock_num                   as     un_lock_num                ,
hours_add(t1.drama_update_time, 8) as     drama_update_time          ,
t1.collect_num                   as     collect_num                ,
t1.update_episode                as     update_episode             ,
-- t1.ip_address                    as     ip_address                 ,
-- t1.campaign_name                 as     campaign_name              ,
-- t1.campaign_id                   as     campaign_id                ,
t1.short_play_name_alias         as     short_play_name_alias       ,
t1.short_play_type               as     short_play_type            ,
sptn.short_play_type_name,
t1.is_use_subtitle               as     is_use_subtitle            ,
t1.is_auth_agent                 as     is_auth_agent,
t2.class_id,  -- 一级分类id
t2.sub_class_id, -- 二级分类id
t2.class_name, -- 一级分类名
t2.sub_class_name, -- 二级分类名
t1.ver,
t1.content_type,
t1.copyright,
hours_add(t1.origin_release_time, 8) as origin_release_time ,
hours_add(t1.pub_time, 8) as pub_time   ,    -- --后台短剧列表上线时间
t1.horizontal_cover_id,
t1.short_play_business,
t1.short_play_screenwriter,
t1.short_play_chief_editor_of,
t1.short_play_chief_editor_of_z,
t1.short_play_content_team,
v.label_id,
v.label_name,
now() as etl_tm
from ods.ods_mg_short_play t1
left join
short_class t2
 on t1.id = t2.short_play_id
 left join
  ( -- --------------一部剧会有多个语言 ------------------
   select  short_play_id,
   array_agg_distinct(language_code ORDER BY language_name ASC)as language_code,
   array_agg_distinct(language_name ORDER BY language_name ASC) as language_name
  from ods.ods_mg_short_play_language
  group by  short_play_id
  ) l
  on t1.id=l.short_play_id
  left join
  label v -- 获取标签 
 on t1.id=v.short_play_id
 left join -- ------------取每部剧首次配置的语言 -------------------
 (select short_play_id,language_code as fst_language_code,language_name as fst_language_name
  from ods.ods_mg_short_play_language
 qualify row_number()over(partition by short_play_id order by create_time,id ) =1
 ) lg
  on t1.id=lg.short_play_id
  left join 
  -- 获取短剧类型中文名称
  (SELECT dict_value as  short_play_type,max(dict_label) as short_play_type_name FROM ods.ods_sys_dict_data where dict_type='short_play_type' 
group by 1 ) sptn
on  t1.short_play_type=sptn.short_play_type