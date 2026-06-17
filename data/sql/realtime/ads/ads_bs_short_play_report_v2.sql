insert overwrite ads.ads_bs_short_play_report_v2 PARTITION(dt='${date_var}')
with real_items as ( -- dwd_real_items_1d
    select t1.dt,t1.ad_unit_id, t1.country_code, coalesce(t2.estimated_earnings / t1.invest_ad_income, 1) as real_items
    from (
             select a.dt,a.ad_unit_id, b.country_code, sum(a.ecpm) as invest_ad_income
             from dwm.dwm_ad_user_ad_impressions_1d a
                      left join dim.dim_user_account_view b on a.user_id = b.user_id
             where a.dt = '${date_var}'
               and a.ecpm > 0
             group by 1, 2,3
         ) t1
    join (
        select dt,ad_unit, country, sum(estimated_earnings) as estimated_earnings
        from dwd.dwd_ad_mg_admob_income_view
        where dt = '${date_var}'
        group by 1, 2,3
    ) t2 on t1.dt=t2.dt and t1.ad_unit_id = t2.ad_unit and t1.country_code = t2.country
), iaa_income as ( -- dwd_iaa_income_1d
    select iaa.dt,iaa.short_play_id,
           sum(iaa.iaa_income_natural* ifnull(real_items.real_items,1)) as iaa_income_natural,
           sum(iaa.iaa_income_other* ifnull(real_items.real_items,1)) as iaa_income_other
    from(
        select a.dt,b.country_code,a.ad_unit_id,sp.short_play_id,
             sum(if(adm.campaign_id is null or adm.campaign_id = '', a.ecpm, 0)) as iaa_income_natural,
             sum(if((adm.campaign_id != '' or adm.campaign_id is not null) and (cp.short_play_id is null or cp.short_play_id = 0 or sp.short_play_id is null or sp.short_play_id = 0 or cp.short_play_id != sp.short_play_id), a.ecpm, 0)) as iaa_income_other
        from dwm.dwm_ad_user_ad_impressions_1d a
        left join dim.dim_user_account_view b on a.user_id=b.user_id
        left join (
            select user_id,campaign_id
            from dwd.dwd_ad_bs_ad_match_view
            where is_stat_report = 1
        )adm on b.user_id=adm.user_id
        left join dim.dim_mg_campaign_info_view cp on adm.campaign_id=cp.campaign_id
        left join dim.dim_short_play_id_info sp on a.short_play_code=sp.short_play_code
        where a.dt='${date_var}' and a.ecpm>0
        group by 1,2,3,4
    ) iaa left join real_items on iaa.dt=real_items.dt and iaa.country_code=real_items.country_code and iaa.ad_unit_id=real_items.ad_unit_id
    group by 1,2
),iaa_match as (-- dwd_iaa_income_match_1d
    select iaa.dt, iaa.short_play_id,
           sum(iaa.iaa_income_match* ifnull(real_items.real_items,1)) as iaa_income_match
    from(
        select a.dt,b.country_code,a.ad_unit_id,cp.short_play_id,
              sum(if(adm.campaign_id != '' , a.ecpm, 0)) as iaa_income_match
        from dwm.dwm_ad_user_ad_impressions_1d a
        left join dim.dim_user_account_view b on a.user_id=b.user_id
        left join (
            select user_id,campaign_id
            from dwd.dwd_ad_bs_ad_match_view
            where is_stat_report = 1
        )adm on b.user_id=adm.user_id
        left join dim.dim_mg_campaign_info_view cp on adm.campaign_id=cp.campaign_id
        where a.dt='${date_var}' and a.ecpm>0
        group by 1,2,3,4
    ) iaa left join real_items on iaa.dt=real_items.dt and iaa.country_code=real_items.country_code and iaa.ad_unit_id=real_items.ad_unit_id
    group by 1, 2
), pay_info as(
    select pay.dt,type,pay.user_id,pay.order_type,pay.short_play_id,pay.pay_amt,adm.campaign_id,cp.short_play_id as cp_short_play_id
    from(
        select dt,1 as type,user_id,order_type,short_play_id,pay_amt
        from dwm.dwm_trade_user_order_1d a
        where a.dt >= '${date_var}' and a.dt < date_add('${date_var}', INTERVAL 1 DAY) and a.order_status in (2,5)
        union all
        select dt,2 as type,user_id,null as order_type,short_play_id,pay_amt
        from dwm.dwm_trade_user_subscribe_1d a
        where a.dt >= '${date_var}' and a.dt < date_add('${date_var}', INTERVAL 1 DAY) and a.status in (1,2,5)
    ) pay
    left join dim.dim_user_account_view acc on pay.user_id=acc.user_id
    left join (
        select user_id,campaign_id from dwd.dwd_ad_bs_ad_match_view where is_stat_report = 1
            )adm on acc.user_id=adm.user_id
    left join dim.dim_mg_campaign_info_view cp on adm.campaign_id=cp.campaign_id
    left anti join dim.dim_white_device_view white on acc.device_code=white.device_code or acc.user_id=white.user_id
), pay_short as (
    select dt,short_play_id,
           sum(if(type=1 and (campaign_id is null or campaign_id = '') and (order_type is null or order_type < 3), pay_amt, 0)) as iap_income_natural,
           sum(if(type=1 and campaign_id != '' and (cp_short_play_id is null or cp_short_play_id != short_play_id)
                      and (order_type is null or order_type < 3), pay_amt, 0)) as iap_income_other,
           sum(if(type=1 and (campaign_id is null or campaign_id = '') and order_type > 2, pay_amt, 0)) as h5_income_natural,
           sum(if(type=1 and campaign_id != '' and (cp_short_play_id is null or cp_short_play_id != short_play_id) and order_type > 2, pay_amt, 0)) as h5_income_other,
           sum(if(type=2 and (campaign_id is null or campaign_id = ''), pay_amt, 0)) as subscription_income_natural,
           sum(if(type=2 and campaign_id != '' and (cp_short_play_id is null or cp_short_play_id != short_play_id), pay_amt, 0)) as subscription_income_other
    from pay_info
    group by 1,2
), cp_short as (
    select dt,cp_short_play_id,
           sum(if(type=1 and campaign_id != '' and (order_type is null or order_type < 3), pay_amt, 0)) as iap_income_match,
           sum(if(type=1 and campaign_id != '' and order_type > 2, pay_amt, 0)) as h5_income_match,
           sum(if(type=2 and campaign_id != '' , pay_amt, 0)) as subscription_income_match
    from pay_info
    group by 1,2
), report as (
    select dt,ods_mg_campaign.short_play_id,
           sum(report.all_pay) as invest_pay_income,
           sum(report.all_ad_income_fix) as invest_ad_income,
           sum(report.spend) as spend
    from ads.ads_bs_day_report_v2 report
    left join ods.ods_mg_campaign on report.campaign_id = ods_mg_campaign.campaign_id
    where report.dt = '${date_var}' and report.campaign_id != ''
    group by 1,2
)
select dt,ifnull(short_play_id,0) as short_play_id,
       sum(iap_income_match),sum(iap_income_natural),sum(iap_income_other),
       sum(iaa_income_match),sum(iaa_income_natural),sum(iaa_income_other),
       sum(subscription_income_match),sum(subscription_income_natural),sum(subscription_income_other),
       sum(h5_income_match),sum(h5_income_natural),sum(h5_income_other),
       sum(invest_pay_income),sum(invest_ad_income),sum(spend),now(),now()
from(
    select coalesce(pay_short.dt,cp_short.dt,report.dt,iaa_income.dt,iaa_match.dt) as dt,
           coalesce(pay_short.short_play_id,cp_short.cp_short_play_id,report.short_play_id,iaa_income.short_play_id,iaa_match.short_play_id) as short_play_id,
           ifnull(iap_income_match,0.00000) as iap_income_match,ifnull(iap_income_natural,0.00000) as iap_income_natural,ifnull(iap_income_other,0.00000) as iap_income_other,
           ifnull(iaa_income_match,0.00000) as iaa_income_match,ifnull(iaa_income_natural,0.00000) as iaa_income_natural,ifnull(iaa_income_other,0.00000) as iaa_income_other,
           ifnull(subscription_income_match,0.00000) as subscription_income_match,ifnull(subscription_income_natural,0.00000) as subscription_income_natural,
           ifnull(subscription_income_other,0.00000) as subscription_income_other,
           ifnull(h5_income_match,0.00000) as h5_income_match,ifnull(h5_income_natural,0.00000) as h5_income_natural, ifnull(h5_income_other,0.00000) as h5_income_other,
           ifnull(invest_pay_income,0.00000) as invest_pay_income,ifnull(invest_ad_income,0.00000) as invest_ad_income,ifnull(spend,0.00000) as spend
    from pay_short
    full join cp_short on pay_short.dt=cp_short.dt and pay_short.short_play_id=cp_short.cp_short_play_id
    full join report on pay_short.dt=report.dt and pay_short.short_play_id=report.short_play_id
    full join iaa_income on pay_short.dt=iaa_income.dt and pay_short.short_play_id=iaa_income.short_play_id
    full join iaa_match on pay_short.dt=iaa_match.dt and pay_short.short_play_id=iaa_match.short_play_id
)t1
group by 1,2;