<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>@yield('title','Learnify Admin')</title>
  <style>
    :root{--primary:#5b55e7;--ink:#191a2c;--muted:#85869a;--bg:#f5f6fb}*{box-sizing:border-box}body{margin:0;font-family:Inter,Segoe UI,Arial,sans-serif;background:var(--bg);color:var(--ink)}
    .layout{display:grid;grid-template-columns:248px 1fr;min-height:100vh}.sidebar{position:sticky;top:0;height:100vh;background:#18182b;color:#fff;padding:24px 18px}.brand{font-size:24px;font-weight:850;margin:4px 10px 32px}.brand span{color:#aaa7ff}.nav a{display:flex;align-items:center;gap:10px;color:#cfd0dc;text-decoration:none;padding:12px 14px;border-radius:10px;margin:5px 0}.nav a:hover,.nav a.active{background:#29294a;color:#fff}.main{min-width:0;padding:28px 34px}.top{display:flex;justify-content:space-between;align-items:center;margin-bottom:24px}.top h1{margin:0;font-size:28px}.card{background:#fff;border-radius:16px;padding:20px;box-shadow:0 8px 30px #24244a0d}.grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:14px}.metric .value{font-size:26px;font-weight:800}.metric .label{color:var(--muted);margin-top:4px}.table-wrap{overflow:auto}.table{width:100%;border-collapse:collapse}.table th,.table td{text-align:left;padding:13px 12px;border-bottom:1px solid #eeeef4}.table th{font-size:12px;color:var(--muted);text-transform:uppercase}.btn{border:0;border-radius:9px;padding:10px 14px;background:var(--primary);color:#fff;font-weight:700;text-decoration:none;cursor:pointer}.btn.light{background:#eeeefe;color:var(--primary)}.btn.danger{background:#fff1f1;color:#d44}.form-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}.field{display:flex;flex-direction:column;gap:6px}.field.full{grid-column:1/-1}.field input,.field textarea,.field select{border:1px solid #dedfeb;border-radius:9px;padding:11px;font:inherit}.flash{background:#dcf8e8;border:1px solid #afe6c5;color:#19704a;padding:12px 14px;border-radius:10px;margin-bottom:16px}.actions{display:flex;gap:7px}.pill{padding:5px 8px;border-radius:999px;font-size:12px;background:#eeeefe;color:var(--primary)}details.card summary{list-style:none}@media(max-width:900px){.layout{grid-template-columns:1fr}.sidebar{position:relative;height:auto}.nav{display:flex;overflow:auto}.nav a{white-space:nowrap}.grid{grid-template-columns:repeat(2,minmax(0,1fr))}.main{padding:20px}.form-grid{grid-template-columns:1fr}}
  </style>
  <style>
    .layout{grid-template-columns:236px minmax(0,1fr)}
    .main{width:100%;max-width:1440px}
    .sidebar,.nav,.top,.card,.field{min-width:0}
    .field input,.field textarea,.field select{width:100%;min-width:0;background:#fff;color:var(--ink)}
    .btn{display:inline-flex;align-items:center;justify-content:center;font:inherit;font-weight:700;line-height:1.25}
    .actions{align-items:center;flex-wrap:wrap}
    .muted,.field small{color:#62657a}
    .top{gap:12px}
    .flash.error{background:#fff2f2;border-color:#f1b6b6;color:#992d2d}
    .flash ul{margin:8px 0 0;padding-left:22px}
    .course-toolbar{display:flex;align-items:center;flex-wrap:wrap;gap:12px;margin-bottom:16px}
    .course-list{display:grid;gap:12px;margin-bottom:24px}
    .course-row{display:grid;grid-template-columns:auto minmax(0,1fr) minmax(0,auto);gap:14px;align-items:start}
    .course-thumb{width:108px;aspect-ratio:16/10;object-fit:cover;border-radius:9px}
    .course-overview:first-child{grid-column:1/3}
    .course-overview h2,#create-course h2{font-size:20px;margin:0 0 8px;overflow-wrap:anywhere}
    .course-overview p{margin:4px 0;overflow-wrap:anywhere}
    .course-controls{display:grid;gap:12px}
    .teacher-assignment .actions{display:grid;grid-template-columns:minmax(0,1fr) auto}
    .course-editor{grid-column:1/3;min-width:0}
    .course-editor[open]{grid-column:1/-1}
    .course-editor summary{cursor:pointer;font-weight:700;color:var(--primary)}
    .course-editor form{margin-top:14px}
    .course-delete{justify-self:end}
    .course-delete .btn{padding-block:6px}
    .form-grid .full{grid-column:1/-1}
    .field-checkbox{display:flex;align-items:center;gap:8px}
    .pill{white-space:nowrap;font-weight:700}
    .pill.published{background:#dff7e9;color:#176446}
    .pill.draft{background:#fff1d6;color:#805715}
    .dashboard-panels{display:grid;grid-template-columns:minmax(0,1.35fr) minmax(0,1fr);gap:16px;margin-top:16px}
    .section-heading{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:12px;margin-bottom:12px}
    .section-heading h2,.section-heading h3{margin:0}
    .directory-filters{align-items:end;margin-bottom:16px}
    .record-details{display:grid;grid-template-columns:auto minmax(0,1fr);gap:12px 18px}
    .record-details dd{margin:0;overflow-wrap:anywhere}
    .metric a{color:var(--ink);text-decoration:none}
    @media(max-width:1050px){
      .layout{grid-template-columns:192px minmax(0,1fr)}
      .main{padding:24px}
      .course-row{grid-template-columns:auto minmax(0,1fr)}
      .course-controls,.course-editor{grid-column:1/-1}
    }
    @media(max-width:760px){
      .layout{grid-template-columns:minmax(0,1fr)}
      .sidebar{position:relative;height:auto;padding:14px 16px}
      .brand{margin:0 0 10px;font-size:22px}
      .nav{display:flex;gap:6px;overflow-x:auto}
      .nav a{padding:9px 11px;margin:0}
      .main{padding:16px}
      .top{margin-bottom:16px}
      .top h1{font-size:24px;overflow-wrap:anywhere}
      .card{padding:15px}
      .course-thumb{width:80px}
      .form-grid{grid-template-columns:minmax(0,1fr)}
      .dashboard-panels{grid-template-columns:minmax(0,1fr)}
    }
    @media(min-width:761px) and (max-width:900px){
      .sidebar{position:sticky;height:100vh}
      .nav{display:block;overflow:visible}
    }
  </style>
</head>
<body>
<div class="layout">
  <aside class="sidebar">
    <div class="brand">Learn<span>ify</span></div>
    <nav class="nav">
      @if(session('admin_role') === 'super_admin')
        <a href="{{ route('admin.dashboard') }}" class="{{ request()->routeIs('admin.dashboard') ? 'active' : '' }}">▦ Dashboard</a>
        <a href="{{ route('admin.courses') }}" class="{{ request()->routeIs('admin.courses','admin.courses.lessons') ? 'active' : '' }}">▤ Courses</a>
        <a href="{{ route('admin.categories') }}" class="{{ request()->routeIs('admin.categories') ? 'active' : '' }}">◫ Categories</a>
        <a href="{{ route('admin.orders') }}" class="{{ request()->routeIs('admin.orders*') ? 'active' : '' }}">↗ Orders</a>
        <a href="{{ route('admin.users') }}" class="{{ request()->routeIs('admin.users') ? 'active' : '' }}">◉ Users</a>
        <a href="{{ route('admin.teachers') }}" class="{{ request()->routeIs('admin.teachers') ? 'active' : '' }}">◉ Teachers</a>
      @else
        <a href="{{ route('admin.teacher.dashboard') }}" class="{{ request()->routeIs('admin.teacher.dashboard') ? 'active' : '' }}">▦ Dashboard</a>
        <a href="{{ route('admin.teacher.courses') }}" class="{{ request()->routeIs('admin.teacher.courses','admin.teacher.courses.lessons','admin.courses','admin.courses.lessons') ? 'active' : '' }}">▤ My Courses</a>
        <a href="{{ route('admin.catalog') }}" class="{{ request()->routeIs('admin.catalog') ? 'active' : '' }}">◫ Published catalog</a>
      @endif
    </nav>
  </aside>
  <main class="main">
    <div class="top">
      <h1>@yield('title','Dashboard')</h1>
      <form method="POST" action="{{ route('admin.logout') }}">@csrf<button class="btn light">Log out</button></form>
    </div>
    @if(session('success'))<div class="flash">{{ session('success') }}</div>@endif
    @if($errors->any())
      <div class="flash error" role="alert">
        <strong>Please check the form.</strong>
        <ul>
          @foreach($errors->all() as $error)
            <li>{{ $error }}</li>
          @endforeach
        </ul>
      </div>
    @endif
    @yield('content')
  </main>
</div>
</body>
</html>
