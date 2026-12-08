//NUMBERSJ JOB 1,NOTIFY=&SYSUID,REGION=0M
//GEN      EXEC PGM=BPXBATCH
//STDOUT   DD SYSOUT=*
//STDERR   DD SYSOUT=*
//STDPARM  DD *
SH cd /z/z68787/cobolcheck &&
mkdir -p testruns &&
sed 's/^cobolcheck\.test\.run *=.*/cobolcheck.test.run = false/'
config.properties > testruns/config-zos-ci.properties &&
rm -f 'testruns/CC##99.CBL' &&
/usr/lpp/java/J17.0_64/bin/java -jar bin/cobol-check-0.2.19.jar
-c testruns/config-zos-ci.properties -p NUMBERS &&
test -s 'testruns/CC##99.CBL'
/*
//         IF (GEN.RC = 0) THEN
//COPY2DS  EXEC PGM=IKJEFT1A
//INUNIX   DD PATH='/z/z68787/cobolcheck/testruns/CC##99.CBL',
//         PATHOPTS=(ORDONLY),FILEDATA=TEXT
//OUTMVS   DD DSN=&SYSUID..CBL(NUMBERS),DISP=SHR
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD *
  OCOPY INDD(INUNIX) OUTDD(OUTMVS) TEXT CONVERT(NO)
/*
//         IF (COPY2DS.RC = 0) THEN
//COBRUN   EXEC IGYWCL
//COBOL.SYSIN  DD DSN=&SYSUID..CBL(NUMBERS),DISP=SHR
//LKED.SYSLMOD DD DSN=&SYSUID..LOAD(NUMBERS),DISP=SHR
//         IF (COBRUN.COBOL.RC LE 4 & COBRUN.LKED.RC = 0) THEN
//RUN      EXEC PGM=NUMBERS
//STEPLIB  DD DSN=&SYSUID..LOAD,DISP=SHR
//         DD DSN=CEE.SCEERUN,DISP=SHR
//         DD DSN=CEE.SCEERUN2,DISP=SHR
//SYSOUT   DD SYSOUT=*
//CEEDUMP  DD DUMMY
//SYSUDUMP DD DUMMY
//         ENDIF
//         ENDIF
//         ENDIF
