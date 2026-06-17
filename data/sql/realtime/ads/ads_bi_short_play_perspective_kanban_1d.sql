/**
create table ads.ads_bi_short_play_perspective_kanban_1d(
    dt               date comment '统计日期',
    short_play_id    bigint comment '短剧id',
    short_play_code  bigint comment '短剧code',
    spend            decimal(20,6) comment '消耗',
    total_income     decimal(20,6) comment '总收入',
    new_income       decimal(20,6) comment '新增用户收入',
    new_unt          bitmap comment '新用户数',
    new_unt_int      bigint comment '新用户数',
    new_pay_unt      bitmap comment '新增付费户数',
    new_pay_unt_int  bigint comment '新增付费用户数',
    etl_tm           datetime comment '清洗时间'
) ENGINE = OLAP
primary KEY(dt,short_play_id,short_play_code) comment '短剧透视看板'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(short_play_id) BUCKETS 3
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);

 */
insert overwrite ads.ads_bi_short_play_perspective_kanban_1d partition(dt='${date_var}')
with new_user as (
    select dt,ifnull(short_play_code,-99) as short_play_code,bitmap_agg(user_id) new_unt,count(distinct user_id) as new_unt_int
    from(
    select dt,user_id,short_play_code
    from dwd.dwd_ad_bs_ad_match_view
    where dt='${date_var}'  and is_valid_report_v3 = 1 -- 注意条件，v3的规则
    and  campaign_id is not null and campaign_id !=''
    union all
    select dt,user_id,-99 as short_play_code
    from dim.dim_user_account_view
    where dt='${date_var}' and user_id not in(
        select user_id
        from dwd.dwd_ad_bs_ad_match_view
        where dt='${date_var}'  and is_valid_report_v3 = 1 -- 注意条件，v3的规则
        and  campaign_id is not null and campaign_id !=''
        group by 1
        )
    )t1
    group by 1,2
)
select t1.dt,
       ifnull(t2.short_play_id,-99) as short_play_id,
       t1.short_play_code,
       t1.spend,
       t1.total_income,
       t1.new_income,
       t1.new_unt,
       t1.new_unt_int,
       t1.new_pay_unt,
       t1.new_pay_unt_int,
       now() as etl_tm
from(
select coalesce(a.dt,n1.dt) as dt,coalesce(a.short_play_code,n1.short_play_code) as short_play_code,
       a.spend,
       a.total_income,
       a.new_income,
       n1.new_unt,
       n1.new_unt_int,
       a.new_pay_unt,
       bitmap_count(a.new_pay_unt) as new_pay_unt_int
from(
    select dt,ifnull(short_play_code,-99) as short_play_code,
           sum(cost_amt) as spend,
           sum(total_amt) as total_income,
           sum(new_user_amt) as new_income,
           bitmap_union(bitmap_andnot(bitmap_or(ifnull(new_iap_pay_unt,to_bitmap(0)),ifnull(new_sub_pay_unt,to_bitmap(0))),to_bitmap(0))) as new_pay_unt
    from ads.ads_wide_short_play_base_data_1d
    where dt='${date_var}'
    group by 1,2
)a
full join new_user n1 on a.dt=n1.dt and a.short_play_code=n1.short_play_code
)t1 left join dim.dim_short_play_id_info t2 on t1.short_play_code=t2.short_play_code;