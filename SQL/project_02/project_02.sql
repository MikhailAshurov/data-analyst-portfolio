-- 1) Определяем регионы с наибольшим количеством зарегистрированных доноров
select region, count(id) as donor_count
from donorsearch.user_anon_data
group by region
order by donor_count desc

-- 2) Изучаем динамику общего количества донаций в месяц за 2022 и 2023 годы
select date_trunc('month', donation_date)::date as month,
count(id) as donation_count
from donorsearch.donation_anon
where donation_date between '2022-01-01' and '2023-12-31'
group by "month"
order by month asc;

-- 3) Определяем наиболее активных доноров в системе, учитывая только данные о зарегистрированных и подтвержденных донациях
select id, confirmed_donations
from donorsearch.user_anon_data
where confirmed_donations>0
order by confirmed_donations desc
limit 10;

-- 4) Оцениваем, как система бонусов влияет на зарегистрированные в системе донации.
with donor_activity as (
select d.id, d.confirmed_donations, coalesce(b.user_bonus_count,0) as user_bonus_count
from donorsearch.user_anon_data as d
left join donorsearch.user_anon_bonus as b on d.id=b.user_id)
select case
	when user_bonus_count>0 then 'Получили бонусы'
	else 'Не получили бонусы'
end as bonus_status,
count(id) as number_of_donors,
avg(confirmed_donations) as average_donations
from donor_activity
group by bonus_status;

-- 5) Исследуем вовлечение новых доноров через социальные сети. Узнать, сколько по каким каналам пришло доноров, и среднее количество донаций по каждому каналу.
select case
	when autho_vk then 'ВКонтакте'
	when autho_ok then 'Одноклассники'
	when autho_tg then 'Телеграмм'
	when autho_yandex then 'Яндекс'
	when autho_google then 'Гугл'
	else 'Без авторизации через соц.сети'
end as социальная_сеть,
count(id) as количество_доноров,
avg (confirmed_donations)
from donorsearch.user_anon_data
group by социальная_сеть
order by количество_доноров desc;
 
-- 6) Сравниваем активность однократных доноров со средней активностью повторных доноров.
with donor_activity as (
select user_id,
count(*) as total_donations,
(max(donation_date)-min(donation_date)) as activity_duration_days,
(max(donation_date)-min(donation_date))/(count(*)-1) as avg_days_between_donations,
extract(year from min(donation_date)) as first_donation_year,
extract(year from age(current_date, min(donation_date))) as year_since_first_donation
from donorsearch.donation_anon
group by user_id
having count(*)>1
)
select first_donation_year,
case when total_donations between 2 and 3 then '2-3 донации'
when total_donations between 4 and 5 then '4-5 донаций'
else '6 и более донаций'
end as donation_frequency,
count(user_id) as donor_count, avg(total_donations) as avg_donations_per_donor, avg(activity_duration_days) as avg_activity_duration_days, avg(avg_days_between_donations) as avg_days_between_donations, avg(year_since_first_donation) AS avg_years_since_first_donation
from donor_activity
GROUP BY first_donation_year, donation_frequency
ORDER BY first_donation_year, donation_frequency;

-- 7) Сравниваем данные о планируемых донациях с фактическими данными, чтобы оценить эффективность планирования.
with planned_donations as (
select distinct user_id, donation_date, donation_type
from donorsearch.donation_plan
),
actual_donations as (
select distinct user_id, donation_date
from donorsearch.donation_anon
),
planned_vs_actual as (
select pd.user_id, pd.donation_date as planned_date, pd.donation_type,
case when ad.user_id is not null then 1
else 0
end as completed
from planned_donations as pd
left join actual_donations as ad on pd.user_id=ad.user_id and pd.donation_date=ad.donation_date)
select donation_type, count(*) as total_planned_donations, sum(completed) as completed_donations, round(sum(completed)*100/count(*),2) as completion_rate
from planned_vs_actual
group by donation_type;