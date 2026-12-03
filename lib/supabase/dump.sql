-- Archive dump made 2026-12-03 07:54 UTC
-- Your schemas, tables, functions, policies, triggers, grants and rows, plus storage bucket settings and policies.
-- No user accounts, no keys, no photo files. Email columns are replaced with placeholders.
begin;
set local check_function_bodies = off;
set local search_path = public, extensions;

create extension if not exists pgcrypto with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;

CREATE OR REPLACE FUNCTION public.is_reviewer()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from public.reviewers where user_id = (select auth.uid()));
$function$
;

CREATE OR REPLACE FUNCTION public.review_entry(entry_id uuid, decision text, feedback_text text DEFAULT NULL::text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.is_reviewer() then
    return false;
  end if;

  if decision not in ('published', 'returned') then
    return false;
  end if;

  update public.entries
  set status = decision,
      feedback = case 
        when decision = 'returned' then feedback_text 
        else null 
      end
  where id = entry_id and status = 'pending';

  return found;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.return_entry_with_feedback(p_entry_id uuid, p_feedback text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF public.is_reviewer() IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Not authorized to return entries'
      USING ERRCODE = '42501';
  END IF;

  IF p_feedback IS NULL OR btrim(p_feedback) = '' THEN
    RAISE EXCEPTION 'Feedback is required'
      USING ERRCODE = '22023';
  END IF;

  UPDATE public.entries
  SET status = 'returned'
  WHERE id = p_entry_id
    AND status = 'pending';

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  INSERT INTO public.entry_review_feedback (entry_id, feedback, updated_at)
  VALUES (p_entry_id, btrim(p_feedback), now())
  ON CONFLICT (entry_id)
  DO UPDATE SET
    feedback = EXCLUDED.feedback,
    updated_at = EXCLUDED.updated_at;

  RETURN TRUE;
END;
$function$
;

create table public.entries (
  id uuid default gen_random_uuid() not null,
  created_at timestamp with time zone default now() not null,
  owner uuid,
  title text not null,
  khmer_title text,
  category text not null,
  province text not null,
  description text not null,
  photo_url text,
  contributor_name text,
  contributor_name_khmer text,
  contributor_name_km text,
  status text default 'pending'::text not null,
  description_km text,
  feedback text,
  constraint entries_pkey PRIMARY KEY (id)
);

create table public.reviewers (
  user_id uuid not null,
  constraint reviewers_pkey PRIMARY KEY (user_id)
);

create table public.entry_review_feedback (
  entry_id uuid not null,
  feedback text not null,
  updated_at timestamp with time zone default now() not null,
  constraint entry_review_feedback_pkey PRIMARY KEY (entry_id)
);

insert into public.entries (id, created_at, owner, title, khmer_title, category, province, description, photo_url, contributor_name, contributor_name_khmer, contributor_name_km, status, description_km, feedback) overriding system value select id, created_at, owner, title, khmer_title, category, province, description, photo_url, contributor_name, contributor_name_khmer, contributor_name_km, status, description_km, feedback from json_populate_recordset(null::public.entries, '[{"id":"a2176aaf-a32f-4a4a-96cb-a75bebaf68d1","created_at":"2026-10-03T18:28:39.203184+00:00","owner":null,"title":"Lighting the House with Oil Lamps","khmer_title":"បំភ្លឺផ្ទះដោយចង្កៀងប្រេង","category":"Lighting","province":"Kampong Speu","description":"How households lit their homes at night before electricity and electric lights became common.","photo_url":"/images/entries/kerosene-lamp.jpg","contributor_name":"Grandpa OU LY","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"របៀបដែលគ្រួសារនានាបំភ្លឺផ្ទះនៅពេលយប់ មុនពេលអគ្គិសនី និងអំពូលអគ្គិសនីក្លាយជារឿងទូទៅ។","feedback":null}, 
 {"id":"ad9e592b-4c99-4acc-9fcf-c8428b668bbf","created_at":"2026-10-03T18:28:39.203184+00:00","owner":null,"title":"Traditional Rice Noodle Press","khmer_title":"ម៉ាស៊ីនកិននំបញ្ចុកបុរាណ","category":"Food Preparation","province":"Kampong Speu","description":"How neighbors collaborated to press fermented rice dough through a suspended wooden lever press (Paen) into boiling cauldrons to make fresh Nom Banh Chhok.","photo_url":"/images/entries/traditional-rice-noodle-press.jpg","contributor_name":"អ្នកស្រី កែវច័ន្ទបូរណ៍","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"របៀបដែលអ្នកជិតខាងបានសហការគ្នា ដោយប្រើឧបករណ៍សង្កត់ធ្វើពីឈើមួយប្រភេទ (ហៅថា «ប៉ែន») ដែលព្យួរទុក ដើម្បីសង្កត់ម្សៅអង្ករដែលបានផ្អាប់រួច ឱ្យធ្លាក់ចូលទៅក្នុងឆ្នាំងទឹកពុះ សម្រាប់ធ្វើជា «នំបញ្ចុក» ស្រស់ៗ។","feedback":null}, 
 {"id":"089a61b5-a986-46bd-9e25-ef8d34b8a621","created_at":"2026-10-03T18:28:39.203184+00:00","owner":null,"title":"Ironing Clothes with a Charcoal Iron","khmer_title":"អ៊ុតសម្លៀកបំពាក់ដោយធ្យុងធ្យូង","category":"Clothing Care","province":"Kampong Speu","description":"How clothes were ironed using a traditional charcoal iron, including how it was heated and used safely.","photo_url":"/images/entries/charcoal-iron.jpg","contributor_name":"Grandma SAY NAI","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"របៀបអ៊ុតសម្លៀកបំពាក់ដោយប្រើដែកអ៊ុតធ្យូងបែបប្រពៃណី រួមទាំងវិធីដុតកម្ដៅ និងរបៀបប្រើប្រាស់ដោយសុវត្ថិភាព។","feedback":null}, 
 {"id":"4d6dc0a5-f41d-4b25-81eb-d695b2f0b16b","created_at":"2026-10-03T18:28:39.203184+00:00","owner":null,"title":"Making Rice Flour with a Traditional Khmer Machine","khmer_title":"កិនម្សៅអង្ករដោយម៉ាស៊ីនខ្មែរបុរាណ","category":"Food Preparation","province":"Kampong Speu","description":"How rice was prepared and processed into flour using a traditional machine, including the steps and tools involved.","photo_url":"/images/entries/rice-flour-machine.jpg","contributor_name":"Grandma SAY NAI","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"របៀបរៀបចំ និងកែច្នៃអង្ករទៅជាម្សៅដោយប្រើម៉ាស៊ីនបែបប្រពៃណី រួមទាំងជំហាន និងឧបករណ៍នានាដែលពាក់ព័ន្ធ។","feedback":null}, 
 {"id":"43095d7e-87cf-47e2-9b9e-eaec0c1515d8","created_at":"2026-10-03T18:53:15.774024+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"Stoking Water in Water Tank","khmer_title":"ការស្តុកទុកទឹកក្នុងពាងទឹក","category":"Water Management","province":"Kampong Speu","description":"They are traditionally made and used to collect and retain rainwater or store household water supply where piped water is limited. Many of these large vessels can hold up to 1,000 liters of water.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/20418cdf-6e84-4fb2-a3e2-1035d7bb957c.jpg","contributor_name":"Ou Ly","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"វត្ថុទាំងនេះត្រូវបានផលិតឡើងតាមរបៀបប្រពៃណី ហើយត្រូវបានប្រើប្រាស់សម្រាប់ប្រមូលនិងរក្សាទុកទឹកភ្លៀង ឬស្តុកទឹកសម្រាប់ប្រើប្រាស់ក្នុងគ្រួសារ ក្នុងករណីដែលការផ្គត់ផ្គង់ទឹកតាមបំពង់មានកម្រិត។ ធុងធំៗទាំងនេះជាច្រើនអាចផ្ទុកទឹកបានរហូតដល់ ១.០០០ លីត្រ។","feedback":null}, 
 {"id":"a47bf721-bf09-42fc-b54b-139d5f381591","created_at":"2026-10-03T18:28:39.203184+00:00","owner":null,"title":"Winnowing Rice by Basket","khmer_title":"បក់អង្ករដោយចង្អេរ","category":"Rice Processing","province":"Kampong Speu","description":"How people separated rice grains from husks and unwanted material using traditional hand-winnowing techniques.","photo_url":"/images/entries/winnowing-rice.jpg","contributor_name":"Grandma SAY NAI","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"របៀបដែលគ្រួសារនៅតាមជនបទប្រមូលផល ហាលឱ្យស្ងួត និងត្បាញដើមរក់ព្រៃ (ក្រម៉ាញ់) ដោយដៃនៅលើកីត្បាញដាក់លើដី ដើម្បីផលិតជាកន្ទេលសម្រាប់ប្រើប្រាស់បានច្រើនយ៉ាង ដូចជាសម្រាប់ទទួលទានអាហារ គេង និងទទួលភ្ញៀវ។","feedback":null}, 
 {"id":"a3df7a1a-f3cb-4290-b2d5-672cb1a6bc68","created_at":"2026-10-03T18:28:39.203184+00:00","owner":null,"title":"Cooking with a Charcoal Stove","khmer_title":"ការដាំស្លដោយចង្ក្រានធ្យូង","category":"Cooking","province":"Kampong Speu","description":"How Khmer families cooked meals using charcoal, including the stove, fuel, cooking process, and types of food prepared.","photo_url":"/images/entries/cooking-stove.jpg","contributor_name":"Grandma SAY NAI","contributor_name_khmer":null,"contributor_name_km":null,"status":"published","description_km":"របៀបដែលគ្រួសារខ្មែរចម្អិនអាហារដោយប្រើធ្យូង រួមមានចង្ក្រាន ប្រេងឥន្ធនៈ (ធ្យូង) ដំណើរការចម្អិន និងប្រភេទអាហារដែលបានរៀបចំ។","feedback":null}, 
 {"id":"19144d19-4252-41a1-951f-e3f910e778e5","created_at":"2026-11-13T16:32:31.190479+00:00","owner":"d2132ea2-3d01-4c36-87ac-34d90806c984","title":"Testing","khmer_title":"សាកល្បង","category":"Clothing Care","province":"Preah Vihear","description":"កំពុងធ្វើតេស្តសម្រាប់មន្ទីរពិសោធន៍ទី ១៣ ដើម្បីមើលថាតើវាចូលទៅក្នុងស្ថានភាពរង់ចាំឬអត់។ នេះគឺជាប្រយោគសាកល្បងដែលមានមួយរយតួអក្សរ។","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/d2132ea2-3d01-4c36-87ac-34d90806c984/b57e0d69-f05b-4ea6-be9a-27a22db1749a.jpg","contributor_name":"Nhao","contributor_name_khmer":null,"contributor_name_km":"ញៅ","status":"returned","description_km":null,"feedback":null}, 
 {"id":"7432e363-7779-4514-8fe1-9585e8f47142","created_at":"2026-10-31T18:03:35.183756+00:00","owner":"457a2e57-0b25-46db-b411-4e1a3dd86a09","title":"Traditional fish trap woven from split bamboo​ (Angrut)","khmer_title":"ឧបករណ៍ចាប់ត្រីបែបបុរាណអង្រុត","category":"Crafts","province":"Kep","description":"The Angrut is a cone-shaped traditional fish trap woven from split bamboo, open at both ends with a wider base and a narrow top opening fitted with inward-pointing bamboo spikes. It is used extensively across rural rice paddy fields and shallow waters during the monsoon and harvest season to catch freshwater fish by rapidly pressing the trap down into the mud.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/457a2e57-0b25-46db-b411-4e1a3dd86a09/65e2f9be-39e7-40a8-bb7b-d5cbb2ce4386.jpg","contributor_name":"Meng Ly","contributor_name_khmer":null,"contributor_name_km":"ម៉េង​ លី","status":"published","description_km":"«អង្គរុត» គឺជាឧបករណ៍ចាប់ត្រីបែបប្រពៃណីដែលមានរាងដូចកោណ ត្បាញឡើងពីបន្ទះឫស្សី។ វាមានរាងបើកចំហនៅចុងទាំងសងខាង ដោយផ្នែកខាងក្រោមមានទំហំធំទូលាយ ហើយផ្នែកខាងលើមានមាត់តូចចង្អៀត ដែលមានបំពាក់ដោយចុងឫស្សីស្រួចៗចង្អុលចូលទៅខាងក្នុង។ ឧបករណ៍នេះត្រូវបានគេប្រើប្រាស់យ៉ាងទូលំទូលាយនៅតាមវាលស្រែ និងតំបន់ទឹកៗក្នុងតំបន់ជនបទ ជាពិសេសក្នុងរដូវវស្សា និងរដូវប្រមូលផល ដើម្បីចាប់ត្រីទឹកសាប ដោយការសង្កត់ឧបករណ៍នេះចុះទៅក្នុងភក់យ៉ាងរហ័ស។","feedback":null}, 
 {"id":"ff63a62e-2b31-42b2-b0c9-4c5151be5c4a","created_at":"2026-11-13T17:39:31.473712+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"Traveling by Roteh Ko","khmer_title":"ការធ្វើរតំណើរដោយរទេះគោ","category":"Crafts","province":"Siem Reap","description":"Handcrafted hardwood cart with large spoked wooden wheels, traditionally pulled by cattle or water buffalo. It served as the primary transport vehicle for rural Cambodian families to haul harvested rice sheaves, firewood, farming tools, and market goods across unpaved village roads.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/c86fbe12-d657-429b-9d72-50a818cd397a.jpg","contributor_name":"Thy Chan","contributor_name_khmer":null,"contributor_name_km":"ធី ចាន់","status":"published","description_km":"រទេះឈើដ៏រឹងមាំដែលផលិតដោយដៃ មានកង់ឈើធំៗដែលមានកាំៗ តាមបែបប្រពៃណីគឺត្រូវបានអូសទាញដោយគោ ឬក្របី។ រទេះនេះគឺជាមធ្យោបាយដឹកជញ្ជូនចម្បងសម្រាប់គ្រួសារនៅតាមជនបទក្នុងប្រទេសកម្ពុជា សម្រាប់ដឹកជញ្ជូនកណ្តាប់ស្រូវដែលច្រូតកាត់រួច អុស ឧបករណ៍កសិកម្ម និងទំនិញសម្រាប់យកទៅលក់នៅផ្សារ តាមដងផ្លូវក្នុងភូមិដែលមិនទាន់ក្រាលកៅស៊ូ។","feedback":null}, 
 {"id":"10006754-4a9c-4de8-94fd-bb60929cce77","created_at":"2026-10-31T16:13:03.819396+00:00","owner":"ed700bd7-d519-43e7-9955-35b5a730c213","title":"Hww","khmer_title":"djh","category":"Food Preparation","province":"Kampong Speu","description":"hhhhhhhhhh dkh","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/ed700bd7-d519-43e7-9955-35b5a730c213/cbf9ed9e-88c0-408e-b090-f68f614828dc.jpg","contributor_name":"dnlk","contributor_name_khmer":null,"contributor_name_km":"","status":"returned","description_km":null,"feedback":null}, 
 {"id":"cb986f09-50e1-4c2e-9b06-bc8ecbd2e87a","created_at":"2026-11-06T02:16:18.539981+00:00","owner":"457a2e57-0b25-46db-b411-4e1a3dd86a09","title":"Traditional Carrying Basket (Kanjer)","khmer_title":"កញ្ជើ","category":"Crafts","province":"Siem Reap","description":"Deeply woven bamboo baskets tied with durable cordage, used with a shoulder pole (Oun/Chhoeng) to carry harvested crops, fruit, or market produce over long distances.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/457a2e57-0b25-46db-b411-4e1a3dd86a09/b7da5ff2-8b16-46e2-906c-4b4296652ddd.jpg","contributor_name":"Ny Roth","contributor_name_khmer":null,"contributor_name_km":"នីរត្ធ","status":"published","description_km":"កញ្ជើ គឺជាកន្ត្រកឫស្សីដ៏រឹងមាំ និងជ្រៅ ដែលត្រូវបានចងភ្ជាប់យ៉ាងរឹងមាំជាមួយនឹងខ្សែឬស្សី ឬពោះវៀនក្របី។ ឧបករណ៍ទាំងនេះត្រូវបានប្រើប្រាស់រួមគ្នាជាមួយនឹងដង្កោ (បង្កោងស្មា) សម្រាប់ផ្ទុក និងយួរ ឬស្មាបន្តោងដឹកជញ្ជូនកសិផល ផ្លែឈើ ឬទំនិញយកទៅលក់នៅផ្សារក្នុងចម្ងាយផ្លូវឆ្ងាយ។","feedback":null}, 
 {"id":"7f081ba7-ef53-49f8-b876-cd8d9a352955","created_at":"2026-11-03T07:41:19.399+00:00","owner":"7f8c878f-8c69-44d8-b0cc-dba6d69b67a7","title":"Test2","khmer_title":"តេស្ត២","category":"Water Management","province":"Battambang","description":"This is the testing.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/7f8c878f-8c69-44d8-b0cc-dba6d69b67a7/ed590a86-3a0f-49fe-a38a-137f149f4951.jpg","contributor_name":"tester","contributor_name_khmer":null,"contributor_name_km":"អ្នកសាកល្បង","status":"returned","description_km":null,"feedback":null}, 
 {"id":"a9f5523e-b008-4aed-be58-44b14822dfd9","created_at":"2026-10-19T17:02:29.123291+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"Watering with a kettle (Kamsiev)","khmer_title":"ការដាំទឹកដោយប្រើកំសៀវ","category":"Cooking","province":"Kampong Speu","description":"The Kamsiev Teuk is a classic spout kettle traditionally crafted from cast aluminum or brass, designed to sit directly over an earthen charcoal or firewood stove. It serves as the primary household tool for boiling water for daily consumption, making herbal decoctions, brewing morning tea or coffee for elders, and sterilizing water before drinking.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/de153ac6-e93d-4863-9bd8-482a20fac735.jpg","contributor_name":"Om Sok","contributor_name_khmer":null,"contributor_name_km":"អ៊ុំ សុខ","status":"published","description_km":"កំសៀវទឹក គឺជាកំសៀវប្រភេទបុរាណដែលមានចំពុះ ផលិតឡើងពីអាលុយមីញ៉ូមចាក់ ឬលង្ហិន ដោយរចនាឡើងសម្រាប់ដាក់ដាំនៅលើចង្ក្រានដីដែលប្រើធ្យូង ឬអុសជាឥន្ធនៈ។ វាគឺជាឧបករណ៍ប្រើប្រាស់ដ៏សំខាន់នៅក្នុងគ្រួសារ សម្រាប់ដាំទឹកទុកប្រើប្រាស់ប្រចាំថ្ងៃ ស្ងោររំងាស់ឱសថបុរាណ ឆុងតែ ឬកាហ្វេសម្រាប់មនុស្សចាស់នៅពេលព្រឹក និងសម្រាប់ដាំទឹកសម្លាប់មេរោគមុននឹងយកទៅបរិភោគ។","feedback":null}, 
 {"id":"a6024a62-a060-444b-8bae-b5c9c58e76ef","created_at":"2026-11-06T02:19:30.897882+00:00","owner":"457a2e57-0b25-46db-b411-4e1a3dd86a09","title":"Using clay pots​(Chhnang Dei) for cooking","khmer_title":"ការប្រើឆ្នាំងដីសម្រាប់ដាំស្ល","category":"Cooking","province":"Kampong Cham","description":"Earthenware cooking pot crafted from terracotta clay, traditionally used over firewood to simmer slow-cooked soups (Samlor Kakor), braised dishes, and herbal medicines.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/457a2e57-0b25-46db-b411-4e1a3dd86a09/a15afb47-befb-4da7-8b93-7570e8aa809e.jpg","contributor_name":"Don Dy","contributor_name_khmer":null,"contributor_name_km":"ដន ឌី","status":"published","description_km":"ឆ្នាំងដីដែលធ្វើឡើងពីដីឥដ្ឋដុត ត្រូវបានប្រើប្រាស់តាមបែបប្រពៃណីសម្រាប់ចម្អិនលើភ្លើងអុស ដើម្បីស្ងោរឬរម្ងាស់អាហារយឺតៗ ដូចជា សម្លកកូរ មុខម្ហូបប្រភេទរម្ងាស់ ឬស្ងោរថ្នាំបុរាណ។","feedback":null}, 
 {"id":"8fb7d738-3395-4945-900d-55540a6c096e","created_at":"2026-10-19T17:10:36.101507+00:00","owner":"9027f977-7934-4239-8255-d153b7c99f11","title":"Using Tbal Thmor​ for grinding","khmer_title":"ការប្រើប្រាស់ត្បាល់ថ្ម","category":"Food Preparation","province":"Kampong Speu","description":"Heavy granite or Tbal Thmor used across rural households for grinding lemongrass, galangal, kaffir lime zest, and spices into fresh Kroeung , as well as crushing garlic and chili for dip sauces (Teuk Trei Kroeung).","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/1794304587813_feature.jpg","contributor_name":"Orm Jinh","contributor_name_khmer":null,"contributor_name_km":"អ៊ុំ​ ជីញ","status":"published","description_km":"ត្បាល់ថ្មក្រានីត ដ៏ធ្ងន់ ដែលត្រូវបានប្រើប្រាស់យ៉ាងទូលំទូលាយនៅក្នុងគ្រួសារនៅតាមជនបទ សម្រាប់បុកគ្រឿងផ្សំដូចជា ស្លឹកគ្រៃ រំដេង សំបកក្រូចសើច និងគ្រឿងទេសផ្សេងៗទៀត ដើម្បីធ្វើជា «គ្រឿង» ស្រស់ៗ ព្រមទាំងសម្រាប់បុកខ្ទឹមស និងម្ទេស ដើម្បីធ្វើទឹកជ្រលក់ (ដូចជា ទឹកត្រីគ្រឿង ជាដើម)។","feedback":null}, 
 {"id":"81fe868b-d609-43f4-958b-0c547bfad916","created_at":"2026-11-14T13:52:45.185792+00:00","owner":"381ccc7b-8d0b-46f2-8859-590d3b3e1d6a","title":"H","khmer_title":"F","category":"Household Crafts","province":"Kampong Thom","description":"Bhhhhhvvvgghhh","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/381ccc7b-8d0b-46f2-8859-590d3b3e1d6a/8cf8f3b3-c16c-4dcc-9a3f-314a6d5c7561.jpeg","contributor_name":"H","contributor_name_khmer":null,"contributor_name_km":"H","status":"returned","description_km":"Ggffffffdddddd","feedback":null}, 
 {"id":"7753aace-01d9-450c-b21f-63ca04c57425","created_at":"2026-11-18T19:33:12.494785+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"Handwoven Reed Mat","khmer_title":"កន្ទេលត្បាញដោយដៃ","category":"Household Crafts","province":"Pursat","description":"Handcrafted floor mat woven from harvested and sun-dried local wild reeds (Kramanh) or pandanus leaves on a ground loom. It served as a versatile, multi-purpose household essential for sitting, dining, resting, and welcoming guests in traditional Khmer homes before synthetic mats became common.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/3885fe70-968c-4558-a749-99da8db8c797.jpg","contributor_name":"Phy Sreymom","contributor_name_khmer":null,"contributor_name_km":"ភី​ ស្រីមុំ","status":"published","description_km":"កន្ទេលត្បាញដោយដៃ ធ្វើឡើងពីស្មៅព្រៃ (ស្មៅក្រញាញ់ ឬដើមរំចេក) ដែលបានកាប់ ហាលស្ងួត និងត្បាញលើកីដី។ វាជាឧប្បករណ៍ប្រើប្រាស់ដ៏សំខាន់ក្នុងផ្ទះ សម្រាប់អង្គុយពិសាអាហារ សម្រាក និងទទួលភ្ញៀវក្នុងជីវភាពរស់នៅប្រពៃណីខ្មែរ។","feedback":null}, 
 {"id":"8fe97b58-b930-4b05-bd50-9ec24356a4d3","created_at":"2026-11-18T19:36:38.413272+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"ff","khmer_title":"ff","category":"Clothing Care","province":"Preah Sihanouk","description":"English: Deeply woven bamboo basket tied with durable cordage, traditionally used with a shoulder pole (Dangkao / Oun/Chhoeng) to carry harvested crops, fruit, or market produce over long distances.   Khmer: កញ្ជើ គឺជាកន្ត្រកឫស្សីដ៏រឹងមាំ និងជ្រៅ ដែលត្រូវបានចងភ្ជាប់យ៉ាងរឹងមាំជាមួយនឹងខ្សែឬស្សី ប្រើប្រាស់រួមគ្នាជាមួយនឹងដង្កោ (បង្កោងស្មា) សម្រាប់ផ្ទុក និងយួរ ឬស្មាបន្តោងដឹកជញ្ជូនកសិផល ផ្លែឈើ ឬទំនិញយកទៅលក់នៅផ្សារក្នុងចម្ងាយផ្លូវឆ្ងាយ។","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/08a7e3e2-44c3-4249-9bf4-ffa554e5a121.jpg","contributor_name":"dh","contributor_name_khmer":null,"contributor_name_km":"dhs","status":"returned","description_km":"English: Deeply woven bamboo basket tied with durable cordage, traditionally used with a shoulder pole (Dangkao / Oun/Chhoeng) to carry harvested crops, fruit, or market produce over long distances.   Khmer: កញ្ជើ គឺជាកន្ត្រកឫស្សីដ៏រឹងមាំ និងជ្រៅ ដែលត្រូវបានចងភ្ជាប់យ៉ាងរឹងមាំជាមួយនឹងខ្សែឬស្សី ប្រើប្រាស់រួមគ្នាជាមួយនឹងដង្កោ (បង្កោងស្មា) សម្រាប់ផ្ទុក និងយួរ ឬស្មាបន្តោងដឹកជញ្ជូនកសិផល ផ្លែឈើ ឬទំនិញយកទៅលក់នៅផ្សារក្នុងចម្ងាយផ្លូវឆ្ងាយ។","feedback":null}, 
 {"id":"e963a368-5122-44c4-b69c-00bbd64a56b7","created_at":"2026-11-18T20:01:30.1771+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"Wooden Cooking Ladle","khmer_title":"វែកឈើ","category":"Cooking","province":"Kampong Speu","description":"Hand-carved from durable local hardwood, this traditional long-handled wooden paddle was an indispensable utensil in rural kitchens. It allowed cooks to stir large cauldrons of boiling soup, porridge, or simmering palm sugar safely from a distance, preventing burns from the intense heat of open firewood stoves.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/162f9f85-cd33-4e64-ae83-6404161965fc.jpg","contributor_name":"Oum Savoeun","contributor_name_khmer":null,"contributor_name_km":"អ៊ុំ សាវឿន","status":"returned","description_km":"វែកឈើឆ្លាក់ចេញពីឈើហូបផ្លែ ឬឈើប្រណិតក្នុងស្រុក មានដងវែង គឺជាឧបករណ៍ប្រើប្រាស់ដ៏មានសារៈសំខាន់ក្នុងផ្ទះបាយជនបទ។ វាជួយឱ្យអ្នកធ្វើម្ហូបអាចកូរឆ្នាំងសម្ល បបរ ឬទឹកត្នោតស្ងោរខាប់យ៉ាងមានសុវត្ថិភាពពីចម្ងាយ ដោយការពារកុំឱ្យកម្ដៅភ្លើងអុសឆេះដៃ។","feedback":null}, 
 {"id":"6463b5df-64a8-4a54-890c-3eca5974b726","created_at":"2026-11-18T20:04:24.801038+00:00","owner":"e1a86699-80b8-431e-8f8d-73d212a72727","title":"Traditional Harvesting Sickle","khmer_title":"កណ្ដៀវច្រូតស្រូវ","category":"Rice Processing","province":"Kampong Chhnang","description":"A small, razor-sharp curved iron blade attached to a short wooden handle designed to fit comfortably in the farmer''s palm. During the dry season harvest, families worked side by side in the fields, using the sickle to reap golden paddy stalks by hand swiftly and efficiently.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/e1a86699-80b8-431e-8f8d-73d212a72727/2691e4a9-29db-438b-8746-76fe37b64511.jpg","contributor_name":"Oum Khom Sothea","contributor_name_khmer":null,"contributor_name_km":"អ៊ុំ ខុមសុធា","status":"published","description_km":"កាំបិតកោងមានផ្លែដែកស្រួចខ្លាំង ភ្ជាប់នឹងដងឈើខ្លីល្មមចាប់កាន់ក្នុងបាតដៃរបស់កសិករ។ ក្នុងរដូវប្រមូលផលស្រូវប្រាំង សមាជិកគ្រួសារតែងតែចុះស្រែធ្វើការរួមគ្នា ដោយប្រើកណ្ដៀវនេះដើម្បីច្រូតកាត់ដើមស្រូវទុំពណ៌មាសដោយដៃយ៉ាងឆាប់រហ័ស។","feedback":null}, 
 {"id":"971edaba-23f4-4fef-8506-28d47cec2500","created_at":"2026-11-22T15:25:16.304755+00:00","owner":"457a2e57-0b25-46db-b411-4e1a3dd86a09","title":"Wooden Cooking Ladle","khmer_title":"វែកឈើ","category":"Cooking","province":"Stung Treng","description":"Hand-carved from durable local hardwood, this traditional long-handled wooden paddle was an indispensable utensil in rural kitchens. It allowed cooks to stir large cauldrons of boiling soup, porridge, or simmering palm sugar safely from a distance, preventing burns from the intense heat of open firewood stoves.","photo_url":"https://wqblrhexygbplmyocaux.supabase.co/storage/v1/object/public/photos/457a2e57-0b25-46db-b411-4e1a3dd86a09/8495a292-2f37-4596-9db1-e3ed3a11b330.jpg","contributor_name":"Oum Khom Sothea","contributor_name_khmer":null,"contributor_name_km":"អ៊ុំ ខុមសុធា","status":"published","description_km":"វែកឈើឆ្លាក់ចេញពីឈើហូបផ្លែ ឬឈើប្រណិតក្នុងស្រុក មានដងវែង គឺជាឧបករណ៍ប្រើប្រាស់ដ៏មានសារៈសំខាន់ក្នុងផ្ទះបាយជនបទ។ វាជួយឱ្យអ្នកធ្វើម្ហូបអាចកូរឆ្នាំងសម្ល បបរ ឬទឹកត្នោតស្ងោរខាប់យ៉ាងមានសុវត្ថិភាពពីចម្ងាយ ដោយការពារកុំឱ្យកម្ដៅភ្លើងអុសឆេះដៃ។","feedback":null}]');

insert into public.reviewers (user_id) overriding system value select user_id from json_populate_recordset(null::public.reviewers, '[{"user_id":"9027f977-7934-4239-8255-d153b7c99f11"}, 
 {"user_id":"e1a86699-80b8-431e-8f8d-73d212a72727"}]');

insert into public.entry_review_feedback (entry_id, feedback, updated_at) overriding system value select entry_id, feedback, updated_at from json_populate_recordset(null::public.entry_review_feedback, '[{"entry_id":"8fe97b58-b930-4b05-bd50-9ec24356a4d3","feedback":"Dmp","updated_at":"2026-11-18T20:06:18.148562+00:00"}, 
 {"entry_id":"e963a368-5122-44c4-b69c-00bbd64a56b7","feedback":"fxpand the cultural context","updated_at":"2026-11-22T15:22:18.689978+00:00"}, 
 {"entry_id":"971edaba-23f4-4fef-8506-28d47cec2500","feedback":"Please expand the cultural context","updated_at":"2026-11-22T15:29:21.610507+00:00"}]');

alter table public.entries add constraint entries_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'published'::text, 'returned'::text]))) NOT VALID;
alter table public.entries add constraint description_min_length CHECK ((char_length(TRIM(BOTH FROM description)) >= 150)) NOT VALID;
alter table public.entries add constraint entries_owner_fkey FOREIGN KEY (owner) REFERENCES auth.users(id) NOT VALID;
alter table public.reviewers add constraint reviewers_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) NOT VALID;
alter table public.entry_review_feedback add constraint entry_review_feedback_entry_id_fkey FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE NOT VALID;

alter table public.entries enable row level security;
alter table public.reviewers enable row level security;
alter table public.entry_review_feedback enable row level security;

drop policy if exists "Reviewers can delete any entry" on public.entries;
create policy "Reviewers can delete any entry" on public.entries as PERMISSIVE for DELETE to authenticated
  using (is_reviewer());

drop policy if exists "Reviewers can update any entry" on public.entries;
create policy "Reviewers can update any entry" on public.entries as PERMISSIVE for UPDATE to authenticated
  using (is_reviewer())
  with check (is_reviewer());

drop policy if exists "anyone can read published entries" on public.entries;
create policy "anyone can read published entries" on public.entries as PERMISSIVE for SELECT to public
  using (((status = 'published'::text) OR (( SELECT auth.uid() AS uid) = owner) OR ( SELECT is_reviewer() AS is_reviewer)));

drop policy if exists "owners add their own entries" on public.entries;
create policy "owners add their own entries" on public.entries as PERMISSIVE for INSERT to authenticated
  with check (((( SELECT auth.uid() AS uid) = owner) AND (status = 'pending'::text)));

drop policy if exists "owners delete their own entries" on public.entries;
create policy "owners delete their own entries" on public.entries as PERMISSIVE for DELETE to public
  using ((auth.uid() = owner));

drop policy if exists "owners edit their own entries" on public.entries;
create policy "owners edit their own entries" on public.entries as PERMISSIVE for UPDATE to authenticated
  using ((( SELECT auth.uid() AS uid) = owner))
  with check (((( SELECT auth.uid() AS uid) = owner) AND ((status = 'pending'::text) OR ( SELECT is_reviewer() AS is_reviewer))));

drop policy if exists "entry owners and reviewers can read feedback" on public.entry_review_feedback;
create policy "entry owners and reviewers can read feedback" on public.entry_review_feedback as PERMISSIVE for SELECT to authenticated
  using (((EXISTS ( SELECT 1
   FROM entries
  WHERE ((entries.id = entry_review_feedback.entry_id) AND (entries.owner = auth.uid())))) OR (is_reviewer() IS TRUE)));

drop policy if exists "Authenticated Users Upload 109j28p_0" on storage.objects;
create policy "Authenticated Users Upload 109j28p_0" on storage.objects as PERMISSIVE for INSERT to authenticated
  with check ((auth.role() = 'authenticated'::text));

drop policy if exists "Public Read Access 109j28p_0" on storage.objects;
create policy "Public Read Access 109j28p_0" on storage.objects as PERMISSIVE for SELECT to anon, authenticated
  using (true);

drop policy if exists "contributors delete their own photos" on storage.objects;
create policy "contributors delete their own photos" on storage.objects as PERMISSIVE for DELETE to authenticated
  using (((bucket_id = 'photos'::text) AND ((storage.foldername(name))[1] = ( SELECT (auth.uid())::text AS uid))));

drop policy if exists "contributors upload into their own folder" on storage.objects;
create policy "contributors upload into their own folder" on storage.objects as PERMISSIVE for INSERT to authenticated
  with check (((bucket_id = 'photos'::text) AND ((storage.foldername(name))[1] = ( SELECT (auth.uid())::text AS uid))));

revoke all on table public.entries from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.entries to anon;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.entries to authenticated;
revoke all on table public.reviewers from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.reviewers to anon;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.reviewers to authenticated;
revoke all on table public.entry_review_feedback from anon, authenticated;
grant select on table public.entry_review_feedback to authenticated;

revoke all on function is_reviewer() from public, anon, authenticated;
grant execute on function is_reviewer() to public;
grant execute on function is_reviewer() to anon;
grant execute on function is_reviewer() to authenticated;
revoke all on function review_entry(uuid,text,text) from public, anon, authenticated;
grant execute on function review_entry(uuid,text,text) to authenticated;
revoke all on function return_entry_with_feedback(uuid,text) from public, anon, authenticated;
grant execute on function return_entry_with_feedback(uuid,text) to anon;
grant execute on function return_entry_with_feedback(uuid,text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('archive-media', 'archive-media', 't', NULL, NULL) on conflict (id) do nothing;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('photos', 'photos', 't', '5242880', '{image/jpeg,image/png,image/webp}') on conflict (id) do nothing;

commit;