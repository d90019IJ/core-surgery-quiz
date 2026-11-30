-- Administrative gradebook: do not create fictitious student submissions.
-- Applies to all ready exam sessions once their scheduled closing time has passed.
create view public.core_quiz_gradebook with (security_invoker=true) as
select s.exam_id,s.student_id,s.name,s.answers,s.score,s.submitted_at,s.survey_complete,
s.question_ids,s.grading_status,s.manual_grades,s.review_note,s.reviewed_at
from public.core_quiz_submissions s
union all
select r.exam_id,r.student_id,r.name,'{}'::jsonb,45,null::timestamptz,false,
array[]::text[],'absent'::text,null::jsonb,'缺考：截止後無交卷紀錄，依規定記為 45 分。'::text,null::timestamptz
from public.core_quiz_roster r join public.core_quiz_exams e on e.id=r.exam_id
where e.opens_at is not null and e.closes_at is not null
and e.closes_at>e.opens_at and statement_timestamp()>=e.closes_at
and not exists(select 1 from jsonb_array_elements(e.questions) q where q->>'pending'='true')
and not exists(select 1 from public.core_quiz_submissions s where s.exam_id=r.exam_id and s.student_id=r.student_id);
revoke all on public.core_quiz_gradebook from public,anon,authenticated;
grant select on public.core_quiz_gradebook to service_role;
comment on view public.core_quiz_gradebook is 'Gradebook policy: rostered students without a submission after closing receive 45, marked absent. Original submissions, pending manual grades, and questionnaire statistics are preserved.';

