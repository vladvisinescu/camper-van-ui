/* File-only B42 VehicleScript.Load checks; no Loaded()/Bullet/game process. */
import java.nio.file.*;
import java.util.*;
import zombie.scripting.*;
import zombie.scripting.objects.*;

public class CheckNativeScripts {
    static void need(boolean ok, String message) { if (!ok) throw new AssertionError(message); }
    static String value(ScriptParser.Block b, String key) {
        var v=b.getValue(key); return v==null?"":v.getValue().trim();
    }
    static void templates(ScriptModule module, Path path)throws Exception {
        String s=ScriptParser.stripComments(Files.readString(path));
        for(String token:ScriptParser.parseTokens(s.substring(s.indexOf('{')+1,s.lastIndexOf('}')))) {
            String[] words=token.substring(0,token.indexOf('{')).trim().split("\\s+");
            // Preserve the third token: generic Block.prettyPrint loses a
            // template's name. Register the original raw template body.
            if(words.length==3 && words[0].equals("template") && words[1].equals("vehicle")) {
                module.vehicleTemplates.getScriptMap().put(words[2],new VehicleTemplate(module,words[2],token));
            }
        }
    }
    @SuppressWarnings("unchecked")
    public static void main(String[] args)throws Exception {
        var module=new ScriptModule();module.name="Base";
        var map=ScriptManager.class.getDeclaredField("moduleMap");map.setAccessible(true);
        ((Map<String,ScriptModule>)map.get(ScriptManager.instance)).put("Base",module);
        for(var field:ScriptManager.class.getDeclaredFields()) {
            if(ScriptBucketCollection.class.isAssignableFrom(field.getType())) {
                field.setAccessible(true);
                ((ScriptBucketCollection<?>)field.get(ScriptManager.instance)).registerModule(module);
            }
        }
        try(var files=Files.list(Path.of(args[0]))) {
            for(Path p:files.filter(p->p.getFileName().toString().startsWith("template_")).toList()) templates(module,p);
        }
        Path payload=Path.of(args[1]); templates(module,payload);
        var parsed=ScriptParser.parse(ScriptParser.stripComments(Files.readString(payload))).children.get(0);
        var body=parsed.getBlock("vehicle","CVUIVWT2");need(body!=null,"Missing vehicle");
        var text=new StringBuilder();body.prettyPrint(0,text);
        var vehicle=new VehicleScript();vehicle.setModule(module);vehicle.Load("CVUIVWT2",text.toString());
        need(vehicle.getSeats()==3 && vehicle.getPassengerCount()==3 && vehicle.getPassengerIndex("FrontLeft")==0
            && vehicle.getPassengerIndex("FrontRight")==1 && vehicle.getPassengerIndex("CVUICamperRear")==2,"Seat order");
        need(vehicle.getWheelCount()==4 && Math.abs(vehicle.getModelScale()-1)<1e-6,"Wheel/physics scale");
        var collisionFlag=VehicleScript.class.getDeclaredField("useChassisPhysicsCollision");collisionFlag.setAccessible(true);
        need(collisionFlag.getBoolean(vehicle) && vehicle.hasPhysicsChassisShape(),"T2 chassis collision disabled");
        need(vehicle.getPhysicsShapeCount()==0,"Inherited vanilla compound collider would use the wrong scale");
        var shape=vehicle.getPhysicsChassisShape();var extent=vehicle.getExtents();var center=vehicle.getCenterOfMassOffset();
        need(Math.abs(shape.x-1.85f)<1e-5 && Math.abs(shape.y-1.50f)<1e-5 && Math.abs(shape.z-4.40f)<1e-5
            && shape.distance(extent)<1e-5,"T2 collision footprint does not match the declared full-size body");
        need(Math.abs(center.x)<1e-5 && Math.abs(center.z)<1e-5 && Math.abs(center.y-.75f)<1e-5,"T2 collider center shifted");
        need(vehicle.getSkinCount()==1,"Inherited vanilla skin would replace the T2 atlas");
        for(String id:List.of("Engine","GasTank","Battery","Muffler","SeatFrontLeft","SeatFrontRight",
            "BrakeFrontLeft","BrakeFrontRight","BrakeRearLeft","BrakeRearRight",
            "SuspensionFrontLeft","SuspensionFrontRight","SuspensionRearLeft","SuspensionRearRight"))
            need(vehicle.getPartById(id)!=null,"Native mechanics lost: "+id);
        need(vehicle.getPartById("TruckBed").container.capacity==160,"Cargo baseline");
        var place=vehicle.getPartById("CVUICamperPlace");
        need(place.container.capacity==0,"Seat marker storage");
        need(place.itemType.equals(List.of("VWT2.CamperSpace")),"Standalone seat marker");
        var markerPath=Path.of(args[2]);
        var marker=ScriptParser.parse(Files.readString(markerPath)).getBlock("module","VWT2");
        need(marker!=null && marker.getBlock("item","CamperSpace")!=null,"Missing packaged seat marker");
        need(vehicle.getPartById("CVUIT2Awning").door!=null,"Awning native state missing");
        need(vehicle.getPartById("DoorMiddleRight").door!=null,"Sliding access is not a door");
        int models=0,panes=0;
        for(var block:parsed.children) if(block.type.equals("model")) {
            models++;
            need(value(block,"scale").equals("0.1"),"Wrong model/vehicle scale composition");
            need(value(block,"shader").equals("vehicle"),"Unexpected shader");
            need(value(block,"mesh").contains("|"),"Missing explicit mesh owner");
        }
        var awning=body.getBlock("part","CVUIT2Awning");
        need(value(awning.getBlock("anim","Open"),"anim").equals("Native awning export"),"Awning take name mismatch");
        need(models==20,"Duplicate render alternatives");
        for(String id:List.of("Windshield","WindshieldRear","WindowFrontLeft","WindowFrontRight",
            "WindowRearLeft","WindowRearRight","CVUIT2WindowMiddleLeft","CVUIT2WindowMiddleRight")) {
            var part=vehicle.getPartById(id);need(part!=null&&part.window!=null,"Missing native pane: "+id);
            need(part.models!=null&&part.models.size()==1,"Missing separate glass model");
            need(part.itemType!=null&&!part.itemType.isEmpty(),"Missing native glass item: "+id);panes++;
        }
        need(vehicle.getPartById("CVUIT2WindowMiddleRight").parent.equals("DoorMiddleRight"),"Sliding pane detached");
        need(vehicle.getPartById("WindshieldRear").parent.equals("DoorRear"),"Hatch pane detached");
        System.out.printf("{\"vehicle_parts_before_camper_mounts\":%d,\"models\":%d,\"glass_panes\":%d,\"passengers\":3,\"wheels\":4,\"native_vehicle_loader\":true,\"collision\":{\"chassis_enabled\":true,\"custom_shapes\":0,\"dimensions_m\":[1.85,1.50,4.40],\"center_m\":[0,0.75,0]},\"game_testing\":false}%n",vehicle.getPartCount(),models,panes);
    }
}
