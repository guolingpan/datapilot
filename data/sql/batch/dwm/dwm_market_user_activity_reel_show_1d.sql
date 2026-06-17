/**
create table dwm.dwm_market_user_activity_reel_show_1d(
    event_name string comment '事件',
    user_id bigint comment "用户id",
    platform varchar(65533) comment "手机系统（1：android 2：ios)",
    os_version varchar(65533) comment "手机具体的系统版本例如 ios17,ios18等",
    sys_language varchar(65533) comment "系统语言",
    app_language varchar(65533) comment "界面语言",
    country_code varchar(65533) comment "国家代码",
    app_version varchar(65533) comment "app版本号",

    activity_id                varchar(65533)  comment '活动id',
    activity_name              varchar(65533)  comment '活动名称',
    audiences_recommend_id     varchar(65533)  comment '受众群id',
    h5_address                 varchar(65533)  comment 'H5链接地址',
    marketing_id               varchar(65533)  comment '营销活动管理ID',
    product_id                 varchar(65533)  comment '商品ID',
    product_type               varchar(65533)  comment '商品类型',
    short_play_code            bigint          comment '短剧id',
    resource_bit_id            varchar(65533)  comment '资源位id',
    scene                      varchar(65533)  comment '场景',
    skip_type                  varchar(65533)  comment '跳转类型/内容类型',

    reg_tm string comment "注册日期（年月日-时分秒)",
    reg_days bigint comment "(事件时间-注册的日期）可以用来判断是否是新老用户",
    reg_device_id varchar(65533) comment "设备id",
    reg_country_code varchar(65533) comment "注册国家",
    reg_platform int comment "注册平台 1：android  2：iOS",
    fst_unlock_sp_id int comment "首次解锁剧id",

    active_cnt bigint comment "次数",


    fst_tm string comment "当天首次曝光时间",
    lst_tm string comment "当天末次曝光时间",
    etl_tm string comment "清洗时间"
) comment 'H5活动'
partitioned by (dt string comment '日期')
stored as orcfile;

 */


insert overwrite table dwm.dwm_market_user_activity_reel_show_1d partition(dt='${date_var}')
with active as (-- 要先去重
    select dt,event_name,user_id,event_id,server_time,platform,os_version,sys_language,app_language,country_code,app_version
    ,u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id

    ,activity_id
    ,activity_name
    ,audiences_recommend_id
    ,h5_address
    ,marketing_id
    ,product_id
    ,product_type
    ,short_play_code
    ,resource_bit_id
    ,scene
    ,skip_type

    from(
        select a.dt,
               a.event_name,
               a.user_id,
               a.event_id,
               a.server_time,
               a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version
               ,u_create_time,u_device_id,u_country_code,u_platform,u_short_play_id

               ,get_json_object(event_extra,'$.activity_id')             as      activity_id
               ,get_json_object(event_extra,'$.activity_name')           as      activity_name
               ,get_json_object(event_extra,'$.audiences_recommend_id')  as      audiences_recommend_id
               ,get_json_object(event_extra,'$.h5_address')              as      h5_address
               ,get_json_object(event_extra,'$.marketing_id')            as      marketing_id
               ,get_json_object(event_extra,'$.product_id')              as      product_id
               ,get_json_object(event_extra,'$.product_type')            as      product_type
               ,get_json_object(event_extra,'$.reel_id')                 as      short_play_code
               ,get_json_object(event_extra,'$.resource_bit_id')         as      resource_bit_id
               ,get_json_object(event_extra,'$.scene')                   as      scene
               ,get_json_object(event_extra,'$.skip_type')               as      skip_type
               ,row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc,a.sort_field ) rn
        from dwd.dwd_flow_app_event_all_user  a
        where a.dt='${date_var}' and a.u_device_id is not null and a.event_name in ('activity_click','activity_reel_show','activity_share_click','recharge_entrance_button_click')
    )t1
    where rn=1
)
select a.event_name,
       a.user_id,
       a.platform,
       a.os_version,
       a.sys_language,
       a.app_language,
       a.country_code,
       a.app_version,

       a.activity_id,
       a.activity_name,
       a.audiences_recommend_id,
       a.h5_address,
       a.marketing_id,
       a.product_id,
       a.product_type,
       cast(a.short_play_code as bigint) short_play_code,
       a.resource_bit_id,
       a.scene,
       a.skip_type,

       a.u_create_time as reg_tm,
       datediff(a.dt,date(a.u_create_time)) as reg_days,
       a.u_device_id as reg_device_id,
       a.u_country_code as reg_country_code,
       a.u_platform as reg_platform,
       a.u_short_play_id as fst_unlock_sp_id,
       count(1) as  active_cnt,-- 解锁次数
       min(server_time) as fst_tm , --  当天首次曝光时间
       max(server_time) as lst_tm,   -- 当天末次曝光时间
       current_timestamp() as etl_tm
from active a
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25;