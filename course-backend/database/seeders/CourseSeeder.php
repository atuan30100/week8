<?php

namespace Database\Seeders;

use App\Models\Course;
use App\Models\CourseCategory;
use App\Models\Lesson;
use Illuminate\Database\Seeder;

class CourseSeeder extends Seeder
{
    public function run(): void
    {
        $video = 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4';
        $categories = [
            'Development' => 'code',
            'Design' => 'brush',
            'Data Science' => 'analytics',
            'Business' => 'business',
        ];

        foreach ($categories as $name => $icon) {
            CourseCategory::firstOrCreate(['name' => $name], ['slug' => str($name)->slug(), 'icon' => $icon]);
        }

        $courses = [
            ['title'=>'Flutter & Dart: Build Real Apps','instructor'=>'Sarah Johnson','category'=>'Development','description'=>'Learn Flutter from the ground up and build polished, production-ready mobile apps.','thumbnail_url'=>'https://images.unsplash.com/photo-1551650975-87deedd944c3?w=900','price'=>49.99,'rating'=>4.9,'recommended'=>true],
            ['title'=>'UI/UX Design Masterclass','instructor'=>'Daniel Kim','category'=>'Design','description'=>'A practical guide to user research, wireframes, visual systems, and interactive prototypes.','thumbnail_url'=>'https://images.unsplash.com/photo-1561070791-2526d30994b5?w=900','price'=>39.99,'rating'=>4.8,'recommended'=>true],
            ['title'=>'Python for Data Science','instructor'=>'Ava Martinez','category'=>'Data Science','description'=>'Explore Python, data analysis, and clear visual storytelling through hands-on projects.','thumbnail_url'=>'https://images.unsplash.com/photo-1526379095098-d400fd0bf935?w=900','price'=>59,'rating'=>4.7,'recommended'=>false],
            ['title'=>'Digital Marketing Essentials','instructor'=>'Noah Williams','category'=>'Business','description'=>'Plan campaigns, understand audiences, and measure modern marketing results.','thumbnail_url'=>'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=900','price'=>34.99,'rating'=>4.8,'recommended'=>false],
        ];

        foreach ($courses as $index => $data) {
            $category = CourseCategory::where('name',$data['category'])->first();
            $course = Course::updateOrCreate(['slug'=>str($data['title'])->slug().'-'.($index+1)], [
                'category_id'=>$category->id,'title'=>$data['title'],'instructor'=>$data['instructor'],'description'=>$data['description'],'thumbnail_url'=>$data['thumbnail_url'],'level'=>'Beginner','price'=>$data['price'],'rating'=>$data['rating'],'student_count'=>($index+1)*1200,'recommended'=>$data['recommended'],'status'=>'published',
            ]);
            if (!$course->lessons()->exists()) {
                foreach ([['Welcome to the course','04:32',true],['Setting up your workspace','12:18',false],['Core concepts and foundations','18:45',false],['Build your first real project','24:10',false]] as $position => $lesson) {
                    Lesson::create(['course_id'=>$course->id,'title'=>$lesson[0],'duration'=>$lesson[1],'video_url'=>$video,'is_preview'=>$lesson[2],'position'=>$position+1]);
                }
            }
        }
    }
}
