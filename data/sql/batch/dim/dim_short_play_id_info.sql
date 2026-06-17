
with mid as (
    select a.short_play_id ,
     a.class_id, -- 二级分类id
     b.parent_id,-- 一级分类id
     b.class_name -- 二级分类名称
    from 
	(
    select short_play_id,class_id ,sort,create_time ,update_time,
	row_number()over(partition by short_play_id order by update_time desc ,sort desc ) as rk
    from  ods.ods_mg_short_play_class 
	) a
    -- where short_play_id=4277
    -- --------取每部剧最新的分类id ---------------
inner join ods.ods_mg_class b on a.class_id=b.id -- 通过分类层级表 关联获取每部剧的分类名称和一级分类id
where    a.rk  =1
),

short_class as (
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
    split(concat_ws(',', COLLECT_list(cast(label_id as string))),',') as label_id,
    split(concat_ws(',',COLLECT_list(label_name)),',' ) as label_name
 from  (
  select  a.short_play_id, a.label_id,b.label_name
  from  ods.ods_mg_short_play_label  a
  left join
  ods.ods_mg_label b
  on a.label_id =b.id
  ORDER BY b.label_name ASC
) a
group by short_play_id
order by short_play_id
)

 insert overwrite table dim.dim_short_play_id_info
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
   cast(from_unixtime(unix_timestamp(t1.release_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string)   as     release_time               ,
t1.cover_id                      as     cover_id                   ,
t1.create_by                     as     create_by                  ,
cast(from_unixtime(unix_timestamp(t1.create_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string)                  as     create_time                ,
t1.update_by                     as     update_by                  ,
cast(from_unixtime(unix_timestamp(t1.update_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string)                  as     update_time                ,
-- t1.remark                        as     remark                     ,
t1.un_lock_num                   as     un_lock_num                ,
cast(from_unixtime(unix_timestamp(t1.drama_update_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) as     drama_update_time          ,
t1.collect_num                   as     collect_num                ,
t1.update_episode                as     update_episode             ,
-- t1.ip_address                    as     ip_address                 ,
-- t1.campaign_name                 as     campaign_name              ,
-- t1.campaign_id                   as     campaign_id                ,
t1.short_play_name_alias         as     short_play_name_alias       ,
t1.short_play_type               as     short_play_type            ,
t1.is_use_subtitle               as     is_use_subtitle            ,
t1.is_auth_agent                 as     is_auth_agent,
cast(t2.class_id as int) as class_id,  -- 一级分类id
t2.sub_class_id, -- 二级分类id
t2.class_name, -- 一级分类名
t2.sub_class_name, -- 二级分类名
t1.ver,
t1.content_type,
t1.copyright,
cast(from_unixtime(unix_timestamp(t1.origin_release_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) as origin_release_time ,
cast(from_unixtime(unix_timestamp(t1.pub_time, 'yyyy-MM-dd HH:mm:ss') + 8 * 3600) AS string) as pub_time   ,    -- --后台短剧列表上线时间
t1.horizontal_cover_id,
t1.short_play_business,
t1.short_play_screenwriter,
t1.short_play_chief_editor_of,
t1.short_play_chief_editor_of_z,
t1.short_play_content_team,
v.label_id,
v.label_name,
cast(current_timestamp() as string) as etl_tm
from ods.ods_mg_short_play t1
left join
short_class t2
 on t1.id = t2.short_play_id
 left join
  ( -- --------------一部剧会有多个语言 ------------------
   select  short_play_id,
  split(CONCAT_WS(',', COLLECT_SET(language_code)),',') as language_code,
  split(CONCAT_WS(',', COLLECT_SET(language_name)),',') as language_name
  from ods.ods_mg_short_play_language
  group by  short_play_id order by language_name
  ) l
  on t1.id=l.short_play_id
  left join
  label v -- 获取标签 
 on t1.id=v.short_play_id
 left join -- ------------取每部剧首次配置的语言 -------------------
 (
 select  short_play_id,fst_language_code,fst_language_name
 from (
 select short_play_id,language_code as fst_language_code,language_name as fst_language_name,
 row_number()over(partition by short_play_id order by create_time,id ) as rk 
  from ods.ods_mg_short_play_language
 ) v where rk  =1
 ) lg
  on t1.id=lg.short_play_id
  
  
  
  
  
  /* 建表语句 
  
  CREATE TABLE dim.`dim_short_play_id_info` (
  `short_play_id` int  COMMENT "自增的主键id，物理意义上的short_play_id ",
  `short_play_code` varchar(65533)  COMMENT "短剧id",
  `short_play_name` varchar(65533)  COMMENT "短剧名称",
  `language_code` array<string>  COMMENT "语言,一部剧会有多个语言",
  `language_name` array<string>  COMMENT "语言中文名称",
  `fst_language_code` varchar(50)  COMMENT "首次配置语言",
  `fst_language_name` varchar(50)  COMMENT "首次配置语言中文名称",
  `completion_status` int  COMMENT "完结状态1更新中2已完结",
  `release_status` int  COMMENT "上架状态'0 未上架 1已上架 2已下架',",
  `total_episodes` int  COMMENT "总集数",
  `recommend_content` varchar(65533)  COMMENT "推荐内容",
  `summary` varchar(65533)  COMMENT "简介",
  `level` int  COMMENT "级别",
  `release_time` string  COMMENT "发布时间-上架、定时上架状态的为+8时区，未上架状态且不为空时是+0时区,默认按utc8使用",
  `cover_id` varchar(65533)  COMMENT "分面id",
  `create_by` varchar(65533)  COMMENT "创建者",
  `create_time` string  COMMENT "创建时间 utc8",
  `update_by` varchar(65533)  COMMENT "更新者",
  `update_time` string  COMMENT "更新时间 utc8",
  `un_lock_num` int  COMMENT "解锁人数",
  `drama_update_time` string  COMMENT "剧集更新时间（基本没用）默认新增短剧的时候 +0 ,新增剧集的时候就+8,默认按utc8使用 ",
  `collect_num` bigint  COMMENT "收藏量",
  `update_episode` int  COMMENT "更新到几集(更新的集数有几集)",
  `short_play_name_alias` varchar(65533)  COMMENT "短剧名称（别名）",
  `short_play_type` int  COMMENT "短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧 ",
  `is_use_subtitle` int  COMMENT "是否使用字幕，0否，1是",
  `is_auth_agent` int  COMMENT "是否有代理商授权 0-没有 1-有",
  `class_id` int  COMMENT "一级分类id ",
  `sub_class_id` int  COMMENT " 二级分类id",
  `class_name` varchar(65533)  COMMENT " 一级分类名",
  `sub_class_name` varchar(65533)  COMMENT " 二级分类名",
  `ver` int  COMMENT "版本号",
  `content_type` int  COMMENT "内容类型 1-女频，2-男频，3-全频",
  `copyright` int  COMMENT "版权",
  `origin_release_time` string  COMMENT "初始上架时间,时区：utc8 （ 取值是第一次 release_time 赋值）",
  `pub_time` string  COMMENT "运营可修改的上架时间，不包括定时上架的未来时间 utc8",
  `horizontal_cover_id` varchar(65533)  COMMENT "横图封面id,时区：utc8",
  `short_play_business` varchar(512)  COMMENT "短剧商务",
  `short_play_screenwriter` varchar(512)  COMMENT "短剧编剧",
  `short_play_chief_editor_of` varchar(512)  COMMENT "短剧主编",
  `short_play_chief_editor_of_z` varchar(512)  COMMENT "短剧总编",
  `short_play_content_team` varchar(512)  COMMENT "短剧内容团队",
  `label_id` array<string>  COMMENT "标签id,一部剧会有多个标签",
  `label_name` array<string>  COMMENT "标签名称,一部剧会有多个标签",
  `etl_tm` string  COMMENT "清洗时间"
)
COMMENT "短剧剧信息表,所有时间字段utc8"
row format delimited fields terminated by '\001' lines terminated by '\n'
STORED AS parquet
*/