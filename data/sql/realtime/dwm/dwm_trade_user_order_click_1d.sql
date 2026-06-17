 
insert overwrite dwm.dwm_trade_user_order_click_1d partition (dt='${date_var}')
with a as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
               row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}'and event_name in ('order_click') and user_id is not null
    ) a1
    where rn=1
)
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,scene,level_type,level_num,
	    resource_bit_id,
	   product_id,
	   sku,
       short_play_code,episode,template_id,	   charge_platform,
	   sort,
	   payment_method,
		lock_begin,monetization_id,audience_id,reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id)) as md5_key,
	  
       platform,
       os_version,
       sys_language,
       app_language,
       country_code,
       app_version,
       scene,
       level_type,
       level_num,
	   
	   resource_bit_id,
	   product_id,
	   sku,
	   
       short_play_code,
       episode,
       template_id,
	   charge_platform,
	   sort,
	   payment_method,
       lock_begin,
	   monetization_id,
	   audience_id,
       reg_tm,
       reg_days,
       reg_device_id,
       reg_country_code,
       reg_platform,
       fst_unlock_sp_id,
	   pay_amt,
	   coins,
	   bouns,
       pay_cnt,
       fst_tm,
       lst_tm,
       now() as etl_tm
from(
    select a.dt,a.user_id,a.platform,a.os_version,a.sys_language,a.app_language,
           a.country_code,a.app_version,
           get_json_object(event_extra,'$.scene') as scene,
           get_json_object(event_extra,'$.level_type') as level_type,
           get_json_object(event_extra,'$.level') as level_num,
		    get_json_object(event_extra,'$.resource_bit_id') as resource_bit_id,
			  get_json_object(event_extra,'$.product_id') as product_id,
			   get_json_object(event_extra,'$.sku') as sku,
           get_json_object(event_extra,'$.reel_id') as short_play_code,
           get_json_object(event_extra,'$.episode') as episode,
           get_json_object(event_extra,'$.template_id') as template_id,    
		   get_json_object(event_extra,'$.platform') as charge_platform,  -- 充值服务商
		   get_json_object(event_extra,'$.sort') as sort,  --  类型
		   get_json_object(event_extra,'$.payment_method') as payment_method,  --  支付方式
           get_json_object(event_extra,'$.lock_begin') as lock_begin,
		   get_json_object(event_extra,'$.Monetization_ID') as monetization_id,
		   get_json_object(event_extra,'$.Audience_ID') as audience_id,
           b.create_time as reg_tm,
           datediff(a.dt,b.create_time) as reg_days,
           b.device_id as reg_device_id,
           b.country_code as reg_country_code,
           b.platform as reg_platform,
           b.short_play_id as fst_unlock_sp_id,
		      sum(get_json_object(event_extra,'$.amount')) as pay_amt, --  本地货币
			    sum(get_json_object(event_extra,'$.coins')) as coins, --  充值获得的coins
				  sum(get_json_object(event_extra,'$.bouns')) as bouns, --  充值获得的bouns
           count(1) as  pay_cnt,-- 展示次数
           min(server_time) as fst_tm , --  当天首次展示时间
           max(server_time) as lst_tm   -- 当天末次展示时间
    from a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29
)t1;




/*
CREATE TABLE dwm.`dwm_trade_user_order_click_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` varchar(65533) NULL COMMENT "手机系统",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version`  varchar(65533) NULL COMMENT "app版本号",
  `scene`        varchar(65533) null comment "场景",
  `level_type`   varchar(65533) NULL COMMENT "实验名",
  `level_num`    varchar(65533) NULL COMMENT "实验分组",
   resource_bit_id varchar(65533) NULL COMMENT "资源位id",
	   product_id varchar(65533) NULL COMMENT "商品id",
	   sku  varchar(65533) NULL COMMENT "sku",
  
   short_play_code      bigint comment '剧code',
   episode              bigint comment '剧集（表示第几集）',
   template_id               varchar(65533) comment '充值模板id',
   charge_platform varchar(65533) comment '充值服务商',
      sort varchar(65533) comment '支付类型',
	   payment_method varchar(65533) comment '支付方式',
   
   lock_begin           int comment '解锁卡点',
   	   monetization_id  int comment '变现策略ID',
	   audience_id  int comment '受众id',
   
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "国家编码",
  `reg_platform` int(11) NULL COMMENT "平台 1-安卓 2-ios",
  `fst_unlock_sp_id` bigint(20) NULL COMMENT "首次解锁剧id",
	   pay_amt decimal(20,6) comment '充值金额(本地货币)',
	   coins  decimal(20,6) comment '充值获得的coins',
	   bouns  decimal(20,6) comment '充值获得的bouns',
       pay_cnt  bigint(20) NULL COMMENT "充值点击次数",
  `fst_tm` datetime NULL COMMENT "当天首次展示时间",
  `lst_tm` datetime NULL COMMENT "当天末次展示时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "recharge_show充值展示轻度汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `user_id`) BUCKETS 1
PROPERTIES (
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

 */