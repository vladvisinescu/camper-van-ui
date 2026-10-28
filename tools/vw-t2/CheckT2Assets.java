/* Offline asset verification with the isolated game's bundled Assimp.
 * No game is launched; no generated Java/class file ships in the vehicle pack.
 */
import jassimp.*;
import java.util.*;
import java.nio.file.*;
public class CheckT2Assets {
 static final AiBuiltInWrapperProvider W=new AiBuiltInWrapperProvider();
 static void require(boolean yes,String message){if(!yes)throw new AssertionError(message);}
 static double[] identity(){return new double[]{1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1};}
 static double[] matrix(AiMatrix4f m){double[] v=new double[16];for(int r=0;r<4;r++)for(int c=0;c<4;c++)v[r*4+c]=m.get(r,c);return v;}
 static double[] multiply(double[] a,double[] b){double[] o=new double[16];for(int r=0;r<4;r++)for(int c=0;c<4;c++)for(int k=0;k<4;k++)o[r*4+c]+=a[r*4+k]*b[k*4+c];return o;}
 static double[] point(double[] m,double x,double y,double z){return new double[]{m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]};}
 static double distance(double[] a,double[] b){double sum=0;for(int i=0;i<3;i++)sum+=(a[i]-b[i])*(a[i]-b[i]);return Math.sqrt(sum);}
 static AiNode find(AiNode n,String name){if(n.getName().equals(name))return n;for(AiNode c:n.getChildren()){AiNode found=find(c,name);if(found!=null)return found;}return null;}
 static AiNode owner(AiNode n){for(int i:n.getMeshes())if(i==0)return n;for(AiNode c:n.getChildren()){AiNode found=owner(c);if(found!=null)return found;}return null;}
 static double[] local(AiNode n,Map<String,AiNodeAnim> channels,boolean last){
  AiNodeAnim c=channels==null?null:channels.get(n.getName());if(c==null)return matrix(n.getTransform(W));
  require(c.getNumPosKeys()>0&&c.getNumRotKeys()>0&&c.getNumScaleKeys()>0,"Incomplete animation channel");
  int p=last?c.getNumPosKeys()-1:0,r=last?c.getNumRotKeys()-1:0,s=last?c.getNumScaleKeys()-1:0;
  double x=c.getRotKeyX(r),y=c.getRotKeyY(r),z=c.getRotKeyZ(r),w=c.getRotKeyW(r);
  double[] m={1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w,0,2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w,0,2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y,0,0,0,0,1};
  double[] scale={c.getScaleKeyX(s),c.getScaleKeyY(s),c.getScaleKeyZ(s)};
  for(int i=0;i<3;i++)for(int j=0;j<3;j++)m[i*4+j]*=scale[j];
  m[3]=c.getPosKeyX(p);m[7]=c.getPosKeyY(p);m[11]=c.getPosKeyZ(p);return m;
 }
 static double[] world(AiNode n,Map<String,AiNodeAnim> channels,boolean last){return multiply(n.getParent()==null?identity():world(n.getParent(),channels,last),local(n,channels,last));}
 static String vector(double[] a){return String.format(Locale.ROOT,"[%.9g,%.9g,%.9g]",a[0],a[1],a[2]);}
 public static void main(String[] args)throws Exception{
  Jassimp.setLibraryLoader(new JassimpLibraryLoader(){public void loadLibrary(){System.load(args[0]);}});
  var flags=EnumSet.of(AiPostProcessSteps.FIND_INSTANCES,AiPostProcessSteps.MAKE_LEFT_HANDED,
    AiPostProcessSteps.LIMIT_BONE_WEIGHTS,AiPostProcessSteps.TRIANGULATE,AiPostProcessSteps.OPTIMIZE_MESHES,
    AiPostProcessSteps.REMOVE_REDUNDANT_MATERIALS,AiPostProcessSteps.JOIN_IDENTICAL_VERTICES);
  int first=1;Path expectedFile;
  if(args[1].equals("--expected")){expectedFile=Path.of(args[2]);first=3;}
  else expectedFile=Path.of(args[1]).getParent().getParent().resolve("native-corners.tsv");
  Map<String,List<double[]>> expected=new HashMap<>();
  for(String line:Files.readAllLines(expectedFile)){
   String[] fields=line.split("\t");require(fields.length==9,"Invalid corner reference");double[] row=new double[8];
   for(int k=0;k<8;k++)row[k]=Double.parseDouble(fields[k+1]);
   expected.computeIfAbsent(fields[0],key->new ArrayList<>()).add(row);
  }
  for(int file=first;file<args.length;file++){
   String path=args[file];AiScene scene=Jassimp.importFile(path,flags);
   require(scene.getNumMeshes()==1,"One complete mesh required: "+path);AiMesh mesh=scene.getMeshes().get(0);
   int count=mesh.getNumVertices();require(count>0&&count<65000,"Native vertex limit: "+path+" "+count);
   require(mesh.hasNormals()&&mesh.hasTexCoords(0),"Normals/atlas UV discarded: "+path);
   double[] lo={1e30,1e30,1e30},hi={-1e30,-1e30,-1e30};
   for(int i=0;i<count;i++){
    double nx=mesh.getNormalX(i),ny=mesh.getNormalY(i),nz=mesh.getNormalZ(i);
    require(Double.isFinite(nx+ny+nz)&&Math.abs(nx*nx+ny*ny+nz*nz-1)<.002,"Invalid native normal: "+path);
    float u=mesh.getTexCoordU(i,0),v=mesh.getTexCoordV(i,0);
    require(Float.isFinite(u)&&Float.isFinite(v)&&u>=-.0001&&u<=1.0001&&v>=-.0001&&v<=1.0001,"Invalid atlas UV: "+path);
    double[] p={mesh.getPositionX(i),mesh.getPositionY(i),mesh.getPositionZ(i)};
    for(int k=0;k<3;k++){require(Double.isFinite(p[k]),"Invalid position");lo[k]=Math.min(lo[k],p[k]);hi[k]=Math.max(hi[k],p[k]);}
   }
   List<double[]> samples=expected.get(Path.of(path).getFileName().toString());require(samples!=null&&!samples.isEmpty(),"Missing expected corners");
   for(double[] sample:samples){
    boolean found=false;
    for(int i=0;i<count&&!found;i++){
     if(Math.abs(sample[0]-mesh.getPositionX(i))>.0001||Math.abs(sample[1]-mesh.getPositionY(i))>.0001||Math.abs(sample[2]-mesh.getPositionZ(i))>.0001)continue;
     // This is the actual static/skinned loader's verified UV conversion.
     if(Math.abs(sample[3]-mesh.getTexCoordU(i,0))>.00001||Math.abs(sample[4]-(1-mesh.getTexCoordV(i,0)))>.00001)continue;
     if(Math.abs(sample[5]-mesh.getNormalX(i))>.0001||Math.abs(sample[6]-mesh.getNormalY(i))>.0001||Math.abs(sample[7]-mesh.getNormalZ(i))>.0001)continue;
     found=true;
    }
    require(found,"UV/normal/axis corner mismatch: "+path+" "+Arrays.toString(sample));
   }
   String clip="";double seconds=0,closure=0,travel=0;int maxWeights=0;
   if(scene.getNumAnimations()>0){
    require(scene.getNumAnimations()==1,"One animation per FBX required");AiAnimation animation=scene.getAnimations().get(0);
    clip=animation.getName();seconds=animation.getDuration()/animation.getTicksPerSecond();require(seconds>.9&&seconds<1.8,"Unexpected clip duration");
    AiNode root=scene.getSceneRoot(W);Map<String,AiNodeAnim> channels=new HashMap<>();
    for(AiNodeAnim c:animation.getChannels())channels.put(c.getNodeName(),c);
    boolean last=path.contains("_Closing");double[][] closed=new double[count][3],opened=new double[count][3];
    double[] weights=new double[count];int[] links=new int[count];
    require(mesh.getBones().size()<=60,"Bone matrix limit");
    for(AiBone bone:mesh.getBones()){
     if(bone.getNumWeights()==0)continue;
     AiNode node=find(root,bone.getName());require(node!=null,"Bone node missing");
     AiMatrix4f bindOffset=bone.getOffsetMatrix(W);require(bindOffset!=null,"Bone offset missing: "+path+" "+bone.getName()+" weights="+bone.getNumWeights());
     double[] offset=matrix(bindOffset);double[] cm=multiply(world(node,channels,last),offset),om=multiply(world(node,channels,!last),offset);
     for(AiBoneWeight weight:bone.getBoneWeights()){
      int i=weight.getVertexId();double w=weight.getWeight();require(i>=0&&i<count&&w>0&&Double.isFinite(w),"Invalid weight");
      double x=mesh.getPositionX(i),y=mesh.getPositionY(i),z=mesh.getPositionZ(i);
      double[] c=point(cm,x,y,z),o=point(om,x,y,z);for(int k=0;k<3;k++){closed[i][k]+=c[k]*w;opened[i][k]+=o[k]*w;}
      weights[i]+=w;links[i]++;
     }
    }
    AiNode meshOwner=owner(root);require(meshOwner!=null,"Mesh node missing");double[] bind=world(meshOwner,null,false);
    for(int i=0;i<count;i++){
     require(Math.abs(weights[i]-1)<.0001&&links[i]<=4,"Weights are not normalized/max-four");maxWeights=Math.max(maxWeights,links[i]);
     closure=Math.max(closure,distance(closed[i],point(bind,mesh.getPositionX(i),mesh.getPositionY(i),mesh.getPositionZ(i))));
     travel=Math.max(travel,distance(closed[i],opened[i]));
    }
    require(closure<.002,"Native closed skin does not recover bind mesh: "+path+" "+closure);
    require(travel>.0001,"Animation does not move vertices: "+path);
   }
   System.out.printf(Locale.ROOT,"{\"file\":\"%s\",\"vertices\":%d,\"triangles\":%d,\"bones\":%d,\"max_weights\":%d,\"clip\":\"%s\",\"seconds\":%.9g,\"closed_skin_error\":%.9g,\"travel\":%.9g,\"raw_min\":%s,\"raw_max\":%s}%n",
     Path.of(path).getFileName().toString(),count,mesh.getNumFaces(),mesh.getBones().size(),maxWeights,clip,seconds,closure,travel,vector(lo),vector(hi));
  }
 }
}
