import 'package:flutter/material.dart';

/// Static editorial content for the landing page (MOCK testimonials).
class FeatureItem {
  const FeatureItem(this.icon, this.title, this.text);
  final IconData icon;
  final String title;
  final String text;
}

class ProcessStep {
  const ProcessStep(this.title, this.text);
  final String title;
  final String text;
}

class Testimonial {
  const Testimonial(this.name, this.course, this.quote);
  final String name;
  final String course;
  final String quote;
}

class HomeContent {
  HomeContent._();

  static const whyUs = [
    FeatureItem(Icons.school_outlined, 'آموزش اصولی و گام‌به‌گام',
        'از مبانی تا تکنیک‌های پیشرفته، با ترتیبی که واقعاً یاد بگیرید.'),
    FeatureItem(Icons.groups_2_outlined, 'کلاس‌های کوچک',
        'ظرفیت محدود برای توجه بیشتر مربی به کار هر هنرجو.'),
    FeatureItem(Icons.videocam_outlined, 'حضوری و آنلاین',
        'هم کلاس حضوری دارید، هم دوره‌های ضبط‌شده با پشتیبانی تلگرام.'),
    FeatureItem(Icons.support_agent_outlined, 'پشتیبانی بعد از کلاس',
        'سؤال‌هایتان را در تلگرام بپرسید و مسیر یادگیری را ادامه دهید.'),
  ];

  static const process = [
    ProcessStep('انتخاب دوره', 'دوره و گروه مناسب خودتان را از میان دوره‌های حضوری یا آنلاین انتخاب کنید.'),
    ProcessStep('ثبت‌نام و رزرو', 'ثبت‌نام خود را در گروه ثبت کنید و فیش پرداخت را در تلگرام ارسال کنید.'),
    ProcessStep('واریز و ارسال فیش', 'مبلغ را واریز و تصویر فیش را با کد پیگیری در تلگرام ارسال کنید.'),
    ProcessStep('تأیید و شروع', 'پس از تأیید پرداخت، ثبت‌نام شما قطعی و دسترسی‌ها فعال می‌شود.'),
  ];

  // MOCK: fictional names/quotes for layout only. Replace with real ones.
  static const testimonials = [
    Testimonial('مریم ر.', 'کیک‌پزی از صفر تا صد',
        'قبل از دوره فقط از روی ویدیو کیک می‌پختم؛ حالا دلیل هر مرحله را می‌دانم و کیک‌هایم بافت یکدست دارند.'),
    Testimonial('نگین ک.', 'تزئین کیک با خامه و باترکریم',
        'جلسه‌ها عملی بود و مربی روی جزئیات کار هرکس وقت می‌گذاشت. اولین سفارشم را بعد از دوره گرفتم.'),
    Testimonial('سحر ا.', 'چیزکیک‌های حرفه‌ای (آنلاین)',
        'ویدیوها واضح بودند و در تلگرام سریع جواب می‌گرفتم. هر وقت لازم بود دوباره مرور می‌کردم.'),
  ];
}
