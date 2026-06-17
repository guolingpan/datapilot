


insert overwrite  ads.ads_bi_short_play_member_td PARTITION(dt='${date_var}')
select
 '${date_var}'
 ,short_play_code
 ,max(if(rnk = 1,short_play_name,null))  short_play_name
 ,max(if(rnk = 1,short_play_name_alias,null))  short_play_name_alias
 ,max(if(rnk = 1,short_play_type,null))  short_play_type
 ,max(if(rnk = 1,language_name,null))  language_name
 ,bitmap_union(all_pay_user_cnt)      all_pay_user_cnt
 ,bitmap_union(pay_user_cnt)          pay_user_cnt
 ,bitmap_union(first_pay_user_cnt)    first_pay_user_cnt
 ,sum(all_income)                     all_income
 ,sum(coin_value)                     coin_value
 ,sum(first_pay_amt)                  first_pay_amt
 ,sum(member_value_split)             member_value_split
 ,sum(reward_ad_income)               reward_ad_income
 ,sum(all_seconds)                    all_seconds
 ,sum(boin_amt)                       boin_amt
 ,sum(boin_cnt)                       boin_cnt
 ,sum(coin_amt)                       coin_amt
 ,sum(coin_cnt)                       coin_cnt
 ,sum(refund_coin_amt)                refund_coin_amt
 ,sum(refund_coin_cnt)                refund_coin_cnt


from
(
  select
  *
  ,row_number() over(PARTITION by  short_play_code order by dt desc ) rnk
  from ads.ads_bi_short_play_member_1d  where dt <=  '${date_var}'
) t
group by 1,2