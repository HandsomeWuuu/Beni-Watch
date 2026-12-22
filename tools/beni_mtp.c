#include <libmtp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
static LIBMTP_mtpdevice_t *dev;
static uint32_t storage;
static void finish(void){LIBMTP_Release_Device(dev);}
static void fail(const char *why){fprintf(stderr,"%s\n",why);if(dev)LIBMTP_Dump_Errorstack(dev);exit(1);}
static LIBMTP_file_t *lookup(uint32_t folder,const char *name, int optional){
 LIBMTP_file_t *list=LIBMTP_Get_Files_And_Folders(dev,storage,folder);
 if (!list && LIBMTP_Get_Errorstack(dev))fail("could not list folder");
 for(LIBMTP_file_t *f=list; f; f=f->next)
  if (f->filename && !strcasecmp(name,f->filename))return f;
 if(!optional)fail("object missing");
 return NULL;
}
int main(int argc,char**argv){
 LIBMTP_raw_device_t *raw=NULL;int count=0;
 LIBMTP_Init();
 if(LIBMTP_Detect_Raw_Devices(&raw,&count) || count!=1 ||
 raw[0].device_entry.vendor_id!=0x091e || raw[0].device_entry.product_id!=0x4f98)fail("Expected one Garmin FR255");
 dev=LIBMTP_Open_Raw_Device_Uncached(raw);
 if(!dev)fail("Could not open");
 atexit(finish);
 if(LIBMTP_Get_Storage(dev,LIBMTP_STORAGE_SORTBY_NOTSORTED)!=0 || !dev->storage)fail("no storage");
 storage=dev->storage->id;
 char *model=LIBMTP_Get_Modelname(dev);
 if(!model || strcasecmp(model,"Forerunner 255"))fail("unexpected model");
 printf("%s, storage %u, available %llu bytes\n",model,storage,(unsigned long long)dev->storage->FreeSpaceInBytes);
 LIBMTP_file_t *g=lookup(LIBMTP_FILES_AND_FOLDERS_ROOT,"Garmin",0);
 LIBMTP_file_t *apps=lookup(g->item_id,"Apps",0);
 if(apps->filetype!=LIBMTP_FILETYPE_FOLDER)fail("not apps folder");
 const char *target="BENI.PRG";
 LIBMTP_file_t *prg=lookup(apps->item_id,target,1);
 printf("GARMIN/Apps (%u) %s %llu bytes\n",apps->item_id,prg?"BENI.PRG exists":"BENI.PRG absent",prg?(unsigned long long)prg->filesize:0);
 if(argc==3 && !strcmp(argv[1],"--install")){
   if(prg) fail("Refusing to replace existing file");
   struct stat st;
   if(stat(argv[2],&st) || !S_ISREG(st.st_mode) || st.st_size<1000 || (uint64_t)st.st_size>dev->storage->FreeSpaceInBytes)fail("invalid PRG or space");
   LIBMTP_file_t *f=LIBMTP_new_file_t();
   f->filename=strdup(target);f->filesize=st.st_size;f->filetype=LIBMTP_FILETYPE_UNKNOWN;
   f->parent_id=apps->item_id; f->storage_id=storage;
   if(LIBMTP_Send_File_From_File(dev,argv[2],f,NULL,NULL))fail("transfer error");
   printf("sent as %s, object %u\n",f->filename,f->item_id);
 } else if(argc==3 && !strcmp(argv[1],"--readback")){
   if(!prg || access(argv[2],F_OK)==0)fail("check readback destination or missing PRG");
   if(LIBMTP_Get_File_To_File(dev,prg->item_id,argv[2],NULL,NULL))fail("readback error");
 }
 return 0;
}
