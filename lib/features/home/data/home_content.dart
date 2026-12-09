import 'package:flutter/material.dart';

/// Static editorial content for the landing page.
/// All text is written in Sarveh's voice: warm, personal, motivating.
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
    FeatureItem(
      Icons.school_outlined,
      'آموزش اصولی، گام‌به‌گام',
      'از مباحث پایه تا تکنیک‌های پیشرفته، همه چیز با ترتیب درست یاد می‌گیرید.',
    ),
    FeatureItem(
      Icons.groups_2_outlined,
      'گروه‌های کوچک',
      'تعداد ثبت‌نام‌های محدود تا من زمان بیشتری به هر یک از شما داشته باشم.',
    ),
    FeatureItem(
      Icons.videocam_outlined,
      'کلاس‌های حضوری و آنلاین',
      'هر دو گزینه دارید. کلاس‌های حضوری و دوره‌های ضبط‌شده با پشتیبانی تلگرام.',
    ),
    FeatureItem(
      Icons.support_agent_outlined,
      'پشتیبانی در تلگرام',
      'سوال خود را در تلگرام بپرسید، من پاسخ می‌دهم و مسیر یادگیری شما ادامه می‌یابد.',
    ),
  ];

  static const process = [
    ProcessStep(
      'انتخاب دوره',
      'دوره و گروه مورد نظرتان را از میان کلاس‌های حضوری یا آنلاین انتخاب کنید.',
    ),
    ProcessStep(
      'ثبت‌نام و رزرو',
      'ثبت‌نام خود را در گروه ثبت کنید و فیش پرداخت را برای من در تلگرام بفرستید.',
    ),
    ProcessStep(
      'واریز و ارسال فیش',
      'مبلغ را واریز کنید و عکس فیش همراه با کد پیگیری را در تلگرام بفرستید.',
    ),
    ProcessStep(
      'تأیید و شروع',
      'بعد از اینکه پرداخت شما تایید شد، ثبت‌نام شما قطعی می‌شود و می‌توانید شروع کنید.',
    ),
  ];

  // MOCK: fictional names/quotes for layout only. Replace with real ones.
  static const testimonials = [
    Testimonial(
      'مریم ر.',
      'کیک‌پزی از صفر تا صد',
      'قبل از این دوره فقط از ویدیوها کیک پخته‌ام. حالا دلیل هر مرحله را می‌دانم و کیک‌هایم یکدست هستند.',
    ),
    Testimonial(
      'نگین ک.',
      'تزئین کیک با خامه و باترکریم',
      'جلسات کاملاً عملی بودند و من روی جزئیات کار هرکسی وقت گذاشتم. اولین سفارشم بعد از این دوره را گرفتم.',
    ),
    Testimonial(
      'سحر ا.',
      'چیزکیک‌های حرفه‌ای (آنلاین)',
      'ویدیوها خیلی واضح بودند و در تلگرام سریع پاسخ می‌گرفتم. هر وقت لازم بود دوباره مرور می‌کردم.',
    ),
  ];
}
