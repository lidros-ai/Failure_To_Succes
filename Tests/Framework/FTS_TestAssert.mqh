#ifndef __FTS_TEST_ASSERT_MQH__
#define __FTS_TEST_ASSERT_MQH__

// Program 2, Phase 03 — minimal MQL5 assertion/result-recording library.
// MQL5 has no built-in xUnit-style framework; this is the smallest one this project needs.

struct SFTSTestAssertionRecord
  {
   string name;
   bool   passed;
   string message;
  };

class CFTSTestAssert
  {
private:
   string                     m_subject;
   int                        m_pass_count;
   int                        m_fail_count;
   SFTSTestAssertionRecord    m_records[];

   void Record(const string name,const bool passed,const string message)
     {
      int index=ArraySize(m_records);
      ArrayResize(m_records,index+1);
      m_records[index].name=name;
      m_records[index].passed=passed;
      m_records[index].message=message;

      if(passed)
         m_pass_count++;
      else
         m_fail_count++;
     }

public:
                     CFTSTestAssert(const string subject)
     {
      m_subject=subject;
      m_pass_count=0;
      m_fail_count=0;
      ArrayResize(m_records,0);
     }

   void Reset()
     {
      m_pass_count=0;
      m_fail_count=0;
      ArrayResize(m_records,0);
     }

   string Subject() const { return(m_subject); }
   int    PassCount() const { return(m_pass_count); }
   int    FailCount() const { return(m_fail_count); }
   int    TotalCount() const { return(m_pass_count+m_fail_count); }
   bool   AllPassed() const { return(m_fail_count==0); }

   int RecordCount() const { return(ArraySize(m_records)); }
   bool GetRecord(const int index,SFTSTestAssertionRecord &out) const
     {
      if(index<0 || index>=ArraySize(m_records))
         return(false);
      out=m_records[index];
      return(true);
     }

   void IsTrue(const string name,const bool condition,const string detail="")
     {
      Record(name,condition,condition ? "" : StringFormat("expected true but was false. %s",detail));
     }

   void IsFalse(const string name,const bool condition,const string detail="")
     {
      Record(name,!condition,!condition ? "" : StringFormat("expected false but was true. %s",detail));
     }

   void AreEqualInt(const string name,const long expected,const long actual,const string detail="")
     {
      bool passed=(expected==actual);
      Record(name,passed,passed ? "" :
             StringFormat("expected %I64d but was %I64d. %s",expected,actual,detail));
     }

   void AreEqualDouble(const string name,const double expected,const double actual,
                       const double tolerance=1e-8,const string detail="")
     {
      bool passed=(MathAbs(expected-actual)<=tolerance);
      Record(name,passed,passed ? "" :
             StringFormat("expected %.8f but was %.8f (tolerance %.8f). %s",
                          expected,actual,tolerance,detail));
     }

   void AreEqualString(const string name,const string expected,const string actual,const string detail="")
     {
      bool passed=(expected==actual);
      Record(name,passed,passed ? "" :
             StringFormat("expected \"%s\" but was \"%s\". %s",expected,actual,detail));
     }

   void IsNull(const string name,const bool is_null,const string detail="")
     {
      Record(name,is_null,is_null ? "" : StringFormat("expected NULL pointer. %s",detail));
     }

   void IsNotNull(const string name,const bool is_null,const string detail="")
     {
      Record(name,!is_null,!is_null ? "" : StringFormat("expected non-NULL pointer. %s",detail));
     }

   void Fail(const string name,const string detail="")
     {
      Record(name,false,detail);
     }
  };

#endif
