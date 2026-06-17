/*CREATE TABLE ads.ads_bi_reward_task_bonus_data_1d_new(
  user_type int comment '1：新用户，2：老用户',
  `platform` int COMMENT '平台 1 安卓 2iOS ',
  `country_code` string COMMENT '投放国家',
  `app_version` string COMMENT 'app版本',
  `source` int COMMENT '来源',
  type string comment '类型',
  task_name string comment '任务名称', 
  `bonus_cost` int  COMMENT 'bonus支出总量',
  `bonus_income` int COMMENT 'bonus收入总量',
  `coin_cost` int COMMENT 'coin支出总量',
  `coin_income` int COMMENT 'coin收入总量',
  `bonus_gain_unt` binary COMMENT 'bonus获得人数',
  `bonus_cost_unt` binary COMMENT 'bonus消耗人数',
  `coin_gain_unt` binary COMMENT 'coin获得人数',
  `coin_cost_unt` binary COMMENT 'coin消耗人数')
  COMMENT '任务中心-bonus分析报表'
PARTITIONED BY (
  `dt` string COMMENT '分区')

CREATE TABLE ads.ads_bi_reward_task_bonus_data_1d_new (
   `dt` date NOT NULL COMMENT '日期(事件时间）',
    user_type int not null comment '1：新用户，2：老用户',
   `platform` int(11) NOT NULL COMMENT '1：匹配到的android   -1:未匹配到的android，2：匹配到的ios  -2:未匹配到的ios ',
   `country_code` varchar(65533) NOT NULL COMMENT '投放国家',
   `app_version` varchar(65533) NOT NULL COMMENT 'app版本',
   `source` int not null COMMENT '来源',
     type string comment '类型',
  task_name string comment '任务名称', 
   `bonus_cost` int  COMMENT 'bonus支出总量',
   `bonus_income` int COMMENT 'bonus收入总量',
   `coin_cost` int COMMENT 'coin支出总量',
   `coin_income` int COMMENT 'coin收入总量',
   `bonus_gain_unt` bitmap COMMENT 'bonus获得人数',
   `bonus_cost_unt` bitmap COMMENT 'bonus消耗人数',
   `coin_gain_unt` bitmap COMMENT 'coin获得人数',
   `coin_cost_unt` bitmap COMMENT 'coin消耗人数'
) ENGINE=OLAP
PRIMARY KEY(`dt`,user_type, `platform`, `country_code`, `app_version`, `source`,`type`,task_name)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`,user_type, `platform`, `country_code`, `app_version`, `source`)
PROPERTIES (
"compression" = "LZ4",
"enable_persistent_index" = "true",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);*/

with  act_user as (
    select dt ,
           user_type,
           platform,
           country_code,
           app_version,
           user_id
    from
        (select
             a.dt ,
             if(a.dt=to_date(a.reg_tm) ,1,2) as user_type ,
             a.platform,
             a.country_code,
             a.app_version,
             a.user_id,
             row_number()over(partition by a.user_id order by a.lst_tm desc ) as rk_desc
         from
             dwm.dwm_user_wide_active_1d a
         where a.dt ='${date_var}'
           and  a.event_name in  ('app_launch', 'app_start','interactive')

        ) v
    where  rk_desc =1
),
bonus as (
  select source,user_id,is_add,gold_type,bonus
  from dwd.dwd_grant_bs_bonus_record_view where to_date(create_time) = '${date_var}' and gold_type IN (1, 2)
)

,

task_info AS (
    SELECT user_id, task_name, type
    FROM dwm.dwm_inter_user_task_finish_1d
    WHERE dt = '${date_var}'group by 1,2,3
)

insert overwrite ads.ads_bi_reward_task_bonus_data_1d_new partition(dt ='${date_var}')
select a.user_type,a.platform,a.country_code,a.app_version,b.source,
       COALESCE(t.type, 'unknown') AS `type`,
       COALESCE(t.task_name, 'unknown') AS task_name,

       sum(if(is_add = 2 AND gold_type = 2,bonus,0)) as bonus_cost,
       sum(if(is_add = 1 AND gold_type = 2,bonus,0)) as bonus_income,
       sum(if(is_add = 2 AND gold_type = 1,bonus,0)) as coin_cost,
       sum(if(is_add = 1 AND gold_type = 1,bonus,0)) as coin_income,
       bitmap_agg(if(is_add = 1 AND gold_type = 2,a.user_id,null)) as bonus_gain_unt,
       bitmap_agg(if(is_add = 2 AND gold_type = 2,a.user_id,null)) as bonus_cost_unt,
       bitmap_agg(if(is_add = 1 AND gold_type = 1,a.user_id,null)) as coin_gain_unt,
       bitmap_agg(if(is_add = 2 AND gold_type = 1,a.user_id,null)) as coin_cost_unt
from act_user a 
inner join bonus b on a.user_id = b.user_id
LEFT JOIN task_info t ON a.user_id = t.user_id
group by 1,2,3,4,5,6,7;


















