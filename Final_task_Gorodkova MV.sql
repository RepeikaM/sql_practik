--Задание 1: Вывести список сотрудников старше 65 лет.
select p.last_name ||' '|| p.first_name || ' '|| p.middle_name  as fio, p.dob , date_part('year',age(current_date, p.dob))::int as years
from person p 
where date_part('year',age(current_date, p.dob))::int > 65
order by years, p.last_name

--Задание 2: Вывести количество вакантных должностей. (Таблица с вакансиями может содержать недостоверные данные, решение должно быть без этой таблицы).

select count(distinct c.vac_id)--1745
from candidate c
where c.vac_id not in 
(
	select distinct vac_id
	from candidate c
	where c.status = 'Принят на работу'
)


--Задание 3: Вывести список проектов и количество сотрудников, задействованных на этих проектах.

select name, employees_id, assigned_id, COUNT(distinct all_users ) as emp_count
from 
(
	select*,
	unnest(array_append(p.employees_id, p.assigned_id)) as all_users
	from projects p 
)
group by name, employees_id, assigned_id

--Задание 4: Получить список сотрудников у которых было повышение заработной платы на 25%

with cte_salary as 
(
	select 
		effective_from,
		emp_id, 
		salary, 
		lag(salary, 1) over (partition by emp_id order by effective_from) as prev_salary
		from employee_salary
)
select emp_id, salary, prev_salary, round((salary - prev_salary)*100/prev_salary,0) as change_percent
from cte_salary 
where prev_salary is not null and ((salary - prev_salary)*100/prev_salary >= 25)
order by emp_id, effective_from


--Задание 5: Вывести среднее значение суммы договора на каждый год, округленное до сотых.

select date_part('year', p.created_at ) as year, round(AVG(amount),2) as avg_amount
from projects p 
group by date_part('year', p.created_at )



--Задание 6: Одним запросом вывести ФИО сотрудников с самым низким и самым высоким окладами за все время.

select concat(p.last_name, ' ', p.first_name, ' ', p.middle_name ) as fio, e2.salary
from person p 
join employee e on p.person_id = e.person_id
join employee_salary e2  on e.emp_id = e2.emp_id
where e2.salary=(select max(e2.salary) from employee_salary e2)
union all
select concat(p.last_name, ' ', p.first_name, ' ', p.middle_name ) as fio, e2.salary
from person p 
join employee e on p.person_id = e.person_id
join employee_salary e2  on e.emp_id = e2.emp_id
where e2.salary=(select min(e2.salary) from employee_salary e2)

--Задание 7: Вывести текущий оклад сотрудников и в формате строки вывести зарплатные грейды, в которые попадает текущий оклад.

with cte_salary as 
(
	select distinct on (emp_id) emp_id, salary, effective_from
	from employee_salary
	order by emp_id, effective_from desc
), 
cte_grade as 
(
	select cs.emp_id, cs.salary, g.grade
	from cte_salary cs
	join employee e on cs.emp_id = e.emp_id
	join grade_salary g on cs.salary between g.min_salary  and g.max_salary
)
select cg.emp_id , cg.salary, string_agg(cg.grade::text, ', ') as grades_as_string
from cte_grade cg
group by cg.emp_id , cg.salary
order by cg.emp_id

--Задание 8: 
--Создайте представление, которое будет содержать следующую информацию:
--● ФИО сотрудника
--● должность сотрудника
--● структурное подразделение, где числится сотрудник
--● количество полных лет сотрудника
--● количество месяцев, сколько сотрудник работает в компании
--● текущий оклад сотрудника
--● массив со списком проектов на которых задействован сотрудник

create view task_8 as 
WITH cte1 AS
(
	select distinct on (emp_id) 
	emp_id,
	salary,
	effective_from
	from employee_salary
	order by 
	emp_id, 
	effective_from desc
),
cte2 AS 
(
	select e.emp_id,
	array_agg(distinct p3.project_id::text) as projects_array
	from employee e
	join hours h on e.emp_id = h. emp_id
	join projects p3 on h.project_id = p3.project_id
	group by e.emp_id
)
SELECT
	concat(p.last_name, ' ', p.first_name, ' ', p.middle_name ) as "ФИО",
	p2.pos_title as "Должность", 
	s.unit_title as "Подразделение",
	date_part('year', age(current_date, p.dob))::int as "Количество лет",
	(date_part('year', age(current_date, e.hire_date::date ))*12 + date_part('month', age(current_date, e.hire_date::date )))::int as "Количество месяцев",
	cte1.salary as "Оклад",
	COALESCE(cte2.projects_array, ARRAY[]::text[]) AS "Миссев_с_проектами"
from person p
join employee e on p.person_id = e.person_id
join "position" p2 on e.pos_id = p2.pos_id
join "structure" s on p2.unit_id = s.unit_id
join cte1 on e.emp_id = cte1.emp_id
left join cte2 on e.emp_id = cte2.emp_id

select*
from task_8
order by "ФИО"
	

