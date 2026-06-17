



SET enable_spill = true;

SET spill_mode =    "force" ;

-- ------------------------------
set query_timeout = 900;

   insert overwrite dwm.`dwm_trade_user_pay_success_1d_mid`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---
with pay_success as (-- 要先去重
   select a.dt,
       a.platform,
       a.user_id,
       a.event_id,
       a.os_version,
       a.sys_language,
       a.country_code,
       a.app_language,
       a.app_version,
       a.event_extra,
       a.server_time --  数据上报时间
 from dwd.dwd_flow_app_event_all_view  a
where a.dt='${date_var}'
and a.event_name in ('pay_success')
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc  ) =1

)


select  a.dt,
        a.user_id,
        a.event_id,
        a.server_time,
        a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
        get_json_object(event_extra,'$.scene') as scene,
        get_json_object(event_extra,'$.amount') as amount,
        get_json_object(event_extra,'$.dollar') as dollar,
        get_json_object(event_extra,'$.reel_id') as short_play_code,
        get_json_object(event_extra,'$.episode') as episode,
        get_json_object(event_extra,'$.is_first') as is_first,
        get_json_object(event_extra,'$.platform') as platform,
        get_json_object(event_extra,'$.sku') as sku,
        get_json_object(event_extra,'$.is_main') as is_main,
        get_json_object(event_extra,'$.product_id') as product_id,
        get_json_object(event_extra,'$.template_id') as template_id,
        get_json_object(event_extra,'$.sort') as sort,
        get_json_object(event_extra,'$.order_no') as order_no,
        get_json_object(event_extra,'$.payment_method') as payment_method,
        get_json_object(event_extra,'$.lock_begin') as lock_begin,
        get_json_object(event_extra,'$.level') as level_num,
        get_json_object(event_extra,'$.level_type') as level_type,
		get_json_object(event_extra,'$.Monetization_ID') as monetization_id,
	    get_json_object(event_extra,'$.Audience_ID') as audience_id,
	    get_json_object(event_extra,'$.activity_id') as activity_id,
	    get_json_object(event_extra,'$.activity_name') as activity_name,
        get_json_object(event_extra,'$.coupon_id') as coupon_id
    from pay_success a
 -- 充值表不要这个条件
 -- where get_json_object(event_extra,'$.reel_id') >0  -- 过滤掉没有剧code的数据-------------
  ;






 /*

CREATE TABLE dwm.dwm_trade_user_pay_success_1d_mid
(
    dt          date not null comment '日期(事件时间）',
    user_id          bigint(20) not null comment '用户id',
    event_id          varchar(65533) NOT NULL COMMENT "事件id",
    server_time         datetime NULL COMMENT "付费时间",
    platform        tinyint comment '手机系统（1:android,2:ios)',
    os_version         string comment '手机具体的系统版本例如 ios17,ios18等',
    sys_language       string comment '系统语言',
    app_language       string comment '界面语言',
    country_code       string comment '国家代码',
    app_version        string comment 'app版本号',

    scene              string comment '场景',
    amount             decimal(20,6) comment '充值金额',
    short_play_code    int(20) comment '剧',
    episode            int(20) comment '记录剧集数值：第一集~第99集 -1~99',
    is_first           int(20) comment '用户充值成功后，判断用户历史支付成功订单数，无历史支付成功订单数则算首次，传入值[0：续订，1：首次]',
    charge_platform    string comment  'Apple、Google play 字段来源 event_extra',
    sku                string comment 'sku_id',
    is_main            int(20) comment '用户充值成功后，判断用户充值的是否为主推商品，传入值[0：非主推，1：主推商品]',
    product_id         int(20) comment '传入后台该位置的商品id',
    template_id        int(20) comment '传入当前sku对应的后台sku模板id',
    sort               string comment '内购：inapp , 订阅：subscribe',
    order_no           string comment  '传入此次订单ID(谷歌、apple支付订单编号)，样例：谷歌：GPA.3366-9961-7850-51797、apple：2000000410791861、cms后台：5878349',
    payment_method     string comment  'Apple、Google play',
    lock_begin         string comment '该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8'

) ENGINE = OLAP
PRIMARY KEY(`dt`, `user_id`, `event_id`)
COMMENT "用户付费剧集pay_success 中间表"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(user_id) BUCKETS 3
PROPERTIES (
"compression" = "ZSTD",
"bloom_filter_columns" = "user_id",
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"partition_live_number" = "5",
"enable_persistent_index" = "false"
);

*/
