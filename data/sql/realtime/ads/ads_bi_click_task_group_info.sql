delete from ads.ads_bi_click_task_group_info where dt>= date_sub('${date_var}', interval 30 day) and dt<= '${date_var}';
insert into ads.ads_bi_click_task_group_info
with pay as(
    select dt,user_id,sum(pay_amt) pay_amt,min(fst_tm) as fst_tm
    from (
        select dt,1 as type,user_id ,pay_amt,fst_tm
        from dwm.dwm_trade_user_order_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}' and order_status in (2,5)
        union all
        select dt,2 as type,user_id ,pay_amt,fst_tm
        from dwm.dwm_trade_user_subscribe_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}' and status in (1,2,5)
        union all
        select dt,3 as type,user_id,ecpm as pay_amt,'9999-12-31' as fst_tm
        from dwm.dwm_ad_user_ad_revenue_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}'
    ) p
    group  by 1,2
),play_pay as(
    select a.dt,a.platform, a.group_name,
           count(distinct a.user_id) as unt,
           sum(b.watch_times) as watch_times,
           count(distinct if(seconds_diff(pay2.fst_tm,a.reg_tm)>=0 and seconds_diff(pay2.fst_tm,a.reg_tm)<=24*3600,a.user_id,null)) as pay_24h_unt
    from ads.ads_bi_click_task_group_info_mid a
    left join (
        select dt, user_id, sum(watch_times) as watch_times
        from dwm.dwm_watch_user_play_time_real_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}'
        group by 1,2
    )b on a.dt=b.dt and a.user_id=b.user_id
    left join (
        select user_id,min(fst_tm) fst_tm from pay group by 1
    )pay2 on a.user_id=pay2.user_id
    where a.dt>=date_sub('${date_var}',interval 30 day) and a.dt<='${date_var}'
    group by 1,2,3
),ltv as(
    select a.dt,a.platform,a.group_name,
           sum(if(datediff(pay.dt,a.dt)=0,pay_amt,null)) as ltv0,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=1,pay_amt,null)) as ltv1,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=2,pay_amt,null)) as ltv2,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=3,pay_amt,null)) as ltv3,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=4,pay_amt,null)) as ltv4,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=5,pay_amt,null)) as ltv5,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=6,pay_amt,null)) as ltv6,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=7,pay_amt,null)) as ltv7,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=8,pay_amt,null)) as ltv8,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=9,pay_amt,null)) as ltv9,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=10,pay_amt,null)) as ltv10,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=11,pay_amt,null)) as ltv11,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=12,pay_amt,null)) as ltv12,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=13,pay_amt,null)) as ltv13,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=14,pay_amt,null)) as ltv14,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=15,pay_amt,null)) as ltv15,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=16,pay_amt,null)) as ltv16,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=17,pay_amt,null)) as ltv17,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=18,pay_amt,null)) as ltv18,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=19,pay_amt,null)) as ltv19,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=20,pay_amt,null)) as ltv20,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=21,pay_amt,null)) as ltv21,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=22,pay_amt,null)) as ltv22,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=23,pay_amt,null)) as ltv23,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=24,pay_amt,null)) as ltv24,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=25,pay_amt,null)) as ltv25,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=26,pay_amt,null)) as ltv26,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=27,pay_amt,null)) as ltv27,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=28,pay_amt,null)) as ltv28,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=29,pay_amt,null)) as ltv29,
           sum(if(datediff(pay.dt,a.dt)>=0 and datediff(pay.dt,a.dt)<=30,pay_amt,null)) as ltv30
    from ads.ads_bi_click_task_group_info_mid a
    left join pay on a.user_id=pay.user_id
    where a.dt>=date_sub('${date_var}',interval 30 day) and a.dt<='${date_var}'
    group by 1,2,3
),retention as (
    select a.dt,a.platform,a.group_name,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=1,active.user_id,null)) as retention1,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=2,active.user_id,null)) as retention2,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=3,active.user_id,null)) as retention3,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=4,active.user_id,null)) as retention4,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=5,active.user_id,null)) as retention5,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=6,active.user_id,null)) as retention6,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=7,active.user_id,null)) as retention7,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=8,active.user_id,null)) as retention8,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=9,active.user_id,null)) as retention9,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=10,active.user_id,null)) as retention10,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=11,active.user_id,null)) as retention11,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=12,active.user_id,null)) as retention12,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=13,active.user_id,null)) as retention13,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=14,active.user_id,null)) as retention14,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=15,active.user_id,null)) as retention15,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=16,active.user_id,null)) as retention16,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=17,active.user_id,null)) as retention17,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=18,active.user_id,null)) as retention18,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=19,active.user_id,null)) as retention19,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=20,active.user_id,null)) as retention20,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=21,active.user_id,null)) as retention21,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=22,active.user_id,null)) as retention22,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=23,active.user_id,null)) as retention23,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=24,active.user_id,null)) as retention24,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=25,active.user_id,null)) as retention25,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=26,active.user_id,null)) as retention26,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=27,active.user_id,null)) as retention27,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=28,active.user_id,null)) as retention28,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=29,active.user_id,null)) as retention29,
           count(distinct if(datediff(active.dt,a.dt)>=0 and datediff(active.dt,a.dt)=30,active.user_id,null)) as retention30
    from ads.ads_bi_click_task_group_info_mid a
    left join (
        select dt,user_id
        from dwm.dwm_user_wide_active_1d
        where dt>=date_sub('${date_var}',interval 30 day) and dt<='${date_var}'
        group by 1,2
    ) active on a.user_id=active.user_id
    where a.dt>=date_sub('${date_var}',interval 30 day) and a.dt<='${date_var}'
    group by 1,2,3
)
select play_pay.dt,ifnull(play_pay.platform,-99) as platform,play_pay.group_name,unt,watch_times,pay_24h_unt,
       retention1,retention2,retention3,retention4,retention5,retention6,retention7,retention8,retention9,retention10,
       retention11,retention12,retention13,retention14,retention15,retention16,retention17,retention18,retention19,retention20,
       retention21,retention22,retention23,retention24,retention25,retention26,retention27,retention28,retention29,retention30,
       ltv0,ltv1,ltv2,ltv3,ltv4,ltv5,ltv6,ltv7,ltv8,ltv9,ltv10,
       ltv11,ltv12,ltv13,ltv14,ltv15,ltv16,ltv17,ltv18,ltv19,ltv20,
       ltv21,ltv22,ltv23,ltv24,ltv25,ltv26,ltv27,ltv28,ltv29,ltv30,
       now() as etl_tm
from play_pay
left join retention on play_pay.dt=retention.dt and play_pay.platform=retention.platform and play_pay.group_name=retention.group_name
left join ltv on play_pay.dt=ltv.dt and play_pay.platform=ltv.platform and play_pay.group_name=ltv.group_name;