

SET enable_spill = true;

-- ------------------------------
set query_timeout = 900;

  insert overwrite dwm.`dwm_trade_user_pay_success_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
select dt,
       user_id,
       md5(concat_ws('_',platform,os_version,sys_language,app_language,country_code,app_version,
       scene,short_play_code,episode, is_first, charge_platform, sku, is_main, product_id, template_id, sort, order_no, payment_method, lock_begin,level_num,level_type,
	    monetization_id,
		   audience_id,activity_id,activity_name,coupon_id
	   )) as md5_key,
       platform,os_version,sys_language,app_language,country_code,app_version,scene,short_play_code,episode, is_first, charge_platform,
       sku, is_main, product_id, template_id, sort, order_no, payment_method, lock_begin,level_num,level_type,
	    monetization_id,
		   audience_id,activity_id,activity_name,coupon_id,
       amount,
       pay_amt,
	   reg_tm,reg_days,
       watch_cnt,
       fst_watch_tm,
       lst_watch_tm,
       now() as etl_tm --  清洗时间
from(

select     a.dt,
           b.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           a.scene,a.short_play_code,a.episode, a.is_first, a.charge_platform, a.sku, a.is_main, a.product_id, a.template_id,
           a.sort, a.order_no, a.payment_method, a.lock_begin,level_num,level_type,
		   monetization_id,
		   audience_id,
           a.activity_id,
           a.activity_name,coupon_id,
           b.create_time as reg_tm,
           datediff(a.dt,date(b.create_time)) as reg_days,
           sum(amount)  as amount,
           sum(dollar)  as pay_amt,
           count(1) as  watch_cnt,-- 付费次数
           min(server_time) as fst_watch_tm , --  当天首次付费时间
           max(server_time) as lst_watch_tm   -- 当天末次付费时间
    from  dwm.`dwm_trade_user_pay_success_1d_mid` a
    inner join dim.dim_user_account_view b on a.user_id=b.user_id
	where  a.dt='${date_var}'
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29
) v
  ;



/*

CREATE TABLE `dwm_trade_user_pay_success_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  platform        tinyint comment '手机系统（1:android,2:ios)',
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `scene` varchar(65533) NULL COMMENT "场景",
  `short_play_code` int(11) NULL COMMENT "剧",
  `episode` int(11) NULL COMMENT "记录剧集数值：第一集~第99集 -1~99",
  `is_first` int(11) NULL COMMENT "用户充值成功后，判断用户历史支付成功订单数，无历史支付成功订单数则算首次，传入值[0：续订，1：首次]",
  `charge_platform` varchar(65533) NULL COMMENT "Apple、Google play 字段来源 event_extra",
  `sku` varchar(65533) NULL COMMENT "sku_id",
  `is_main` int(11) NULL COMMENT "用户充值成功后，判断用户充值的是否为主推商品，传入值[0：非主推，1：主推商品]",
  `product_id` int(11) NULL COMMENT "传入后台该位置的商品id",
  `template_id` int(11) NULL COMMENT "传入当前sku对应的后台sku模板id",
  `sort` varchar(65533) NULL COMMENT "内购：inapp , 订阅：subscribe",
  `order_no` varchar(65533) NULL COMMENT "传入此次订单ID(谷歌、apple支付订单编号)，样例：谷歌：GPA.3366-9961-7850-51797、apple：2000000410791861、cms后台：5878349",
  `payment_method` varchar(65533) NULL COMMENT "Apple、Google play",
  `lock_begin` varchar(65533) NULL COMMENT "该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8",
  `amount` decimal(20,6) NULL COMMENT "充值金额",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` int(11) NULL COMMENT "注册后到付费天数（针对注册的日期）可以用来判断是否是新老用户",
  `pay_cnt` int(11) NULL COMMENT "付费次数",
  `fst_tm` datetime NULL COMMENT "当天首次付费时间",
  `lst_tm` datetime NULL COMMENT "当天末次付费时间",
  `etl_tm` datetime NULL COMMENT "清洗时间"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "用户付费剧集pay_success 轻度汇总表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`user_id`) BUCKETS 3
PROPERTIES (
"bloom_filter_columns" = "reg_days, reg_tm",
"compression" = "ZSTD",
"enable_persistent_index" = "false",
"fast_schema_evolution" = "true",
"replicated_storage" = "true",
"replication_num" = "3"
);

*/
