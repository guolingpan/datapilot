insert overwrite ads.ads_cms_card_bin_rank
select ifnull(card_bin,'') as card_bin,ifnull(order_country_code,'') as country_code,
       count(if(order_status in(2,3,8,4,5),1,null)) as success_pay_cnt,
       count(if(dispute_status > 0 and order_status in(2,3,8,4,5),1,null))as refuse_pay_cnt,
       ifnull(round(count(if(dispute_status > 0 and order_status in(2,3,8,4,5),1,null))/count(if(order_status in(2,3,8,4,5),1,null)),4),0) as rate,
       now() as etl_tm
from dwd.dwd_trade_third_pay_order_view
group by 1,2;